import "dotenv/config";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { createServer } from "http";
import { Server } from "socket.io";
import { PrismaClient, LedgerType, RoomStatus } from "@prisma/client";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { AccessToken } from "livekit-server-sdk";
import { buildFeatureRoutes } from "./features";
import { z } from "zod";

const prisma = new PrismaClient();
const app = express();
const httpServer = createServer(app);
const io = new Server(httpServer, { cors: { origin: process.env.CLIENT_ORIGIN || "*" } });
const PORT = Number(process.env.PORT || 4000);
const JWT_SECRET = process.env.JWT_SECRET;
if (!JWT_SECRET) throw new Error("JWT_SECRET is required");

app.use(helmet());
app.use(cors({ origin: process.env.CLIENT_ORIGIN || "*" }));
app.use(express.json({ limit: "1mb" }));

type AuthRequest = express.Request & { userId?: string; role?: string };
function auth(req: AuthRequest, res: express.Response, next: express.NextFunction) {
  const token = req.headers.authorization?.replace(/^Bearer /, "");
  if (!token) return res.status(401).json({ error: "Authentication required" });
  try {
    const payload = jwt.verify(token, JWT_SECRET!) as { sub: string; role: string };
    req.userId = payload.sub;
    req.role = payload.role;
    next();
  } catch { return res.status(401).json({ error: "Invalid or expired token" }); }
}
function admin(req: AuthRequest, res: express.Response, next: express.NextFunction) {
  if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
  next();
}
const signToken = (u: { id: string; role: string }) =>
  jwt.sign({ sub: u.id, role: u.role }, JWT_SECRET!, { expiresIn: "7d" });


app.get("/health", (_req, res) => res.json({ ok: true, app: "Cupcake API" }));

app.post("/api/auth/register", async (req, res) => {
  const schema = z.object({
    username: z.string().min(3).max(24).regex(/^[a-zA-Z0-9_]+$/),
    email: z.string().email(),
    password: z.string().min(8).max(72)
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: "Invalid registration data" });
  try {
    const passwordHash = await bcrypt.hash(parsed.data.password, 12);
    const user = await prisma.user.create({
      data: { ...parsed.data, passwordHash },
      select: { id: true, username: true, email: true, role: true, coins: true }
    });
    return res.status(201).json({ token: signToken(user), user });
  } catch { return res.status(409).json({ error: "Username or email already exists" }); }
});

app.post("/api/auth/login", async (req, res) => {
  const parsed = z.object({ email: z.string().email(), password: z.string() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: "Email and password required" });
  const user = await prisma.user.findUnique({ where: { email: parsed.data.email } });
  if (!user || !(await bcrypt.compare(parsed.data.password, user.passwordHash)))
    return res.status(401).json({ error: "Incorrect email or password" });
  const safeUser = { id: user.id, username: user.username, email: user.email, role: user.role, coins: user.coins };
  return res.json({ token: signToken(safeUser), user: safeUser });
});

app.get("/api/me", auth, async (req: AuthRequest, res) => {
  const user = await prisma.user.findUnique({
    where: { id: req.userId! },
    select: { id: true, username: true, displayName: true, email: true, role: true, coins: true, diamonds: true, avatarUrl: true, bio: true, vipLevel: true }
  });
  if (!user) return res.status(404).json({ error: "User not found" });
  res.json(user);
});

app.get("/api/rooms", async (_req, res) => {
  const rooms = await prisma.room.findMany({
    where: { status: RoomStatus.OPEN },
    include: { owner: { select: { id: true, username: true, avatarUrl: true } }, _count: { select: { gifts: true } } },
    orderBy: { createdAt: "desc" }
  });
  res.json(rooms);
});

app.post("/api/rooms", auth, async (req: AuthRequest, res) => {
  const parsed = z.object({ title: z.string().min(3).max(60), description: z.string().max(180).optional() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: "Room title must be 3–60 characters" });
  const room = await prisma.room.create({ data: { ...parsed.data, ownerId: req.userId! } });
  await prisma.roomSeat.createMany({ data: Array.from({ length: 8 }, (_, i) => ({ roomId: room.id, seatNo: i + 1 })) });
  res.status(201).json(room);
});

app.post("/api/rooms/:id/close", auth, async (req: AuthRequest, res) => {
  const room = await prisma.room.findUnique({ where: { id: req.params.id } });
  if (!room) return res.status(404).json({ error: "Room not found" });
  if (room.ownerId !== req.userId && req.role !== "ADMIN") return res.status(403).json({ error: "Not room owner" });
  await prisma.room.update({ where: { id: room.id }, data: { status: RoomStatus.CLOSED } });
  io.to(room.id).emit("room:closed");
  res.json({ ok: true });
});

app.get("/api/gifts", async (_req, res) => {
  res.json(await prisma.gift.findMany({ where: { enabled: true }, orderBy: { coinCost: "asc" } }));
});

app.post("/api/rooms/:id/gifts", auth, async (req: AuthRequest, res) => {
  const parsed = z.object({ giftId: z.string(), receiverId: z.string(), quantity: z.number().int().min(1).max(20) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: "Invalid gift request" });
  const [gift, room, receiver] = await Promise.all([
    prisma.gift.findUnique({ where: { id: parsed.data.giftId } }),
    prisma.room.findUnique({ where: { id: req.params.id } }),
    prisma.user.findUnique({ where: { id: parsed.data.receiverId } })
  ]);
  if (!gift || !gift.enabled || !room || room.status !== "OPEN" || !receiver)
    return res.status(404).json({ error: "Gift, room, or receiver unavailable" });
  if (receiver.id === req.userId) return res.status(400).json({ error: "You cannot send a gift to yourself" });
  const total = gift.coinCost * parsed.data.quantity;
  try {
    const tx = await prisma.$transaction(async (db) => {
      const sender = await db.user.findUnique({ where: { id: req.userId! } });
      if (!sender) throw new Error("INSUFFICIENT_COINS");
      const debit = await db.user.updateMany({ where: { id: sender.id, coins: { gte: total } }, data: { coins: { decrement: total } } });
      if (debit.count !== 1) throw new Error("INSUFFICIENT_COINS");
      await db.user.update({ where: { id: receiver.id }, data: { coins: { increment: total } } });
      const giftTx = await db.giftTransaction.create({
        data: { senderId: sender.id, receiverId: receiver.id, roomId: room.id, giftId: gift.id, quantity: parsed.data.quantity, totalCoins: total }
      });
      await db.walletLedger.createMany({ data: [
        { userId: sender.id, type: LedgerType.GIFT_SENT, amount: -total, note: `Sent ${gift.name}` },
        { userId: receiver.id, type: LedgerType.GIFT_RECEIVED, amount: total, note: `Received ${gift.name}` }
      ] });
      return giftTx;
    });
    io.to(room.id).emit("gift:received", { sender: req.userId, receiver: receiver.id, gift, quantity: parsed.data.quantity });
    res.status(201).json(tx);
  } catch (e) {
    if (e instanceof Error && e.message === "INSUFFICIENT_COINS") return res.status(400).json({ error: "Not enough coins" });
    res.status(500).json({ error: "Could not send gift" });
  }
});

app.get("/api/wallet/ledger", auth, async (req: AuthRequest, res) => {
  const entries = await prisma.walletLedger.findMany({ where: { userId: req.userId! }, orderBy: { createdAt: "desc" }, take: 50 });
  res.json(entries);
});

// Development-only test credit. Production top-ups must use verified payment webhooks.
app.post("/api/dev/wallet/credit", auth, async (req: AuthRequest, res) => {
  if (process.env.NODE_ENV === "production") return res.status(404).end();
  const parsed = z.object({ amount: z.number().int().min(1).max(10000) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: "Invalid amount" });
  const updated = await prisma.$transaction(async db => {
    const user = await db.user.update({ where: { id: req.userId! }, data: { coins: { increment: parsed.data.amount } } });
    await db.walletLedger.create({ data: { userId: user.id, type: LedgerType.TOPUP, amount: parsed.data.amount, note: "Development test credit" } });
    return user;
  });
  res.json({ coins: updated.coins });
});

app.get("/api/admin/overview", auth, admin, async (_req, res) => {
  const [users, rooms, gifts, transactions] = await Promise.all([
    prisma.user.count(), prisma.room.count(), prisma.gift.count(), prisma.giftTransaction.count()
  ]);
  res.json({ users, rooms, gifts, giftTransactions: transactions });
});

// Create a short-lived signed LiveKit token. The client cannot choose its own identity or permissions.
app.post("/api/rooms/:id/token", auth, async (req: AuthRequest, res) => {
  const room = await prisma.room.findUnique({ where: { id: req.params.id } });
  if (!room || room.status !== "OPEN") return res.status(404).json({ error: "Room unavailable" });
  const livekitUrl = process.env.LIVEKIT_URL;
  const apiKey = process.env.LIVEKIT_API_KEY;
  const apiSecret = process.env.LIVEKIT_API_SECRET;
  if (!livekitUrl || !apiKey || !apiSecret)
    return res.status(503).json({ error: "Voice service is not configured. Add LiveKit credentials." });

  const user = await prisma.user.findUnique({ where: { id: req.userId! }, select: { id: true, username: true } });
  if (!user) return res.status(404).json({ error: "User not found" });

  const at = new AccessToken(apiKey, apiSecret, {
    identity: user.id,
    name: user.username,
    ttl: "1h"
  });
  const seat = await prisma.roomSeat.findFirst({ where: { roomId: room.id, userId: req.userId! } });
  const canPublish = room.ownerId === req.userId || Boolean(seat);
  at.addGrant({ roomJoin: true, room: room.id, canPublish, canSubscribe: true, canPublishData: true });
  const token = await at.toJwt();
  res.json({ serverUrl: livekitUrl, token, roomName: room.id, identity: user.id });
});

const featureRouter = buildFeatureRoutes(prisma, io);
app.use("/api", (req, res, next) => {
  if (req.path === "/vip/plans") return next();
  return auth(req as AuthRequest, res, next);
}, featureRouter);

io.use((socket, next) => {
  try {
    const token = String(socket.handshake.auth?.token || "");
    const payload = jwt.verify(token, JWT_SECRET!) as { sub: string };
    socket.data.userId = payload.sub;
    next();
  } catch { next(new Error("Unauthorized")); }
});
io.on("connection", socket => {
  socket.on("room:join", async (roomId: string) => {
    if (typeof roomId !== "string" || roomId.length > 64) return;
    const room = await prisma.room.findUnique({ where: { id: roomId } });
    if (!room || room.status !== "OPEN") return;
    socket.join(roomId);
    socket.to(roomId).emit("room:member_joined", { userId: socket.data.userId });
  });
  socket.on("room:leave", (roomId: string) => {
    socket.leave(roomId);
    socket.to(roomId).emit("room:member_left", { userId: socket.data.userId });
  });
});

httpServer.listen(PORT, () => console.log(`Cupcake API listening on :${PORT}`));
