import { Router, Request, Response } from "express";
import { PrismaClient, LedgerType, WithdrawalStatus, ReportStatus } from "@prisma/client";
import { z } from "zod";
import type { Server } from "socket.io";
import { RoomServiceClient } from "livekit-server-sdk";

type AuthRequest = Request & { userId?: string; role?: string };
export function buildFeatureRoutes(prisma: PrismaClient, io?: Server) {
  const router = Router();

  // Public VIP catalog
  router.get("/vip/plans", async (_req, res) => {
    res.json(await prisma.vipPlan.findMany({ where: { enabled: true }, orderBy: { level: "asc" } }));
  });

  // Buy VIP using coins. Atomic wallet debit + entitlement grant.
  router.post("/vip/purchase", async (req: AuthRequest, res: Response) => {
    const body = z.object({ planId: z.string() }).safeParse(req.body);
    if (!body.success || !req.userId) return res.status(400).json({ error: "Invalid request" });
    const plan = await prisma.vipPlan.findUnique({ where: { id: body.data.planId } });
    if (!plan || !plan.enabled) return res.status(404).json({ error: "VIP plan unavailable" });
    try {
      const result = await prisma.$transaction(async tx => {
        const user = await tx.user.findUnique({ where: { id: req.userId! } });
        if (!user) throw new Error("INSUFFICIENT_COINS");
        const base = user.vipExpiresAt && user.vipExpiresAt > new Date() ? user.vipExpiresAt : new Date();
        const expires = new Date(base.getTime() + plan.durationDays * 86400000);
        const debit = await tx.user.updateMany({
          where: { id: user.id, coins: { gte: plan.priceCoins } },
          data: { coins: { decrement: plan.priceCoins }, vipLevel: plan.level, vipExpiresAt: expires }
        });
        if (debit.count !== 1) throw new Error("INSUFFICIENT_COINS");
        const updated = await tx.user.findUniqueOrThrow({ where: { id: user.id } });
        await tx.walletLedger.create({ data: { userId: user.id, type: LedgerType.VIP_PURCHASE, amount: -plan.priceCoins, note: `Purchased ${plan.name}` } });
        return { coins: updated.coins, vipLevel: updated.vipLevel, vipExpiresAt: updated.vipExpiresAt };
      });
      return res.json(result);
    } catch (e) {
      if (e instanceof Error && e.message === "INSUFFICIENT_COINS") return res.status(400).json({ error: "Not enough coins" });
      return res.status(500).json({ error: "VIP purchase failed" });
    }
  });

  // User submits a withdrawal request; balance is reserved immediately.
  router.post("/wallet/withdrawals", async (req: AuthRequest, res: Response) => {
    const body = z.object({
      amount: z.number().int().min(100),
      method: z.string().min(2).max(30),
      accountRef: z.string().min(4).max(120)
    }).safeParse(req.body);
    if (!body.success || !req.userId) return res.status(400).json({ error: "Invalid withdrawal details" });
    try {
      const withdrawal = await prisma.$transaction(async tx => {
        const user = await tx.user.findUnique({ where: { id: req.userId! } });
        if (!user) throw new Error("INSUFFICIENT_DIAMONDS");
        const reserve = await tx.user.updateMany({ where: { id: user.id, diamonds: { gte: body.data.amount } }, data: { diamonds: { decrement: body.data.amount } } });
        if (reserve.count !== 1) throw new Error("INSUFFICIENT_DIAMONDS");
        await tx.walletLedger.create({ data: { userId: user.id, type: LedgerType.WITHDRAWAL, amount: -body.data.amount, note: "Withdrawal requested; amount reserved" } });
        return tx.withdrawal.create({ data: { userId: user.id, ...body.data } });
      });
      return res.status(201).json(withdrawal);
    } catch (e) {
      if (e instanceof Error && e.message === "INSUFFICIENT_DIAMONDS") return res.status(400).json({ error: "Not enough diamonds" });
      return res.status(500).json({ error: "Withdrawal request failed" });
    }
  });

  router.get("/wallet/withdrawals", async (req: AuthRequest, res: Response) => {
    if (!req.userId) return res.status(401).json({ error: "Unauthorized" });
    res.json(await prisma.withdrawal.findMany({ where: { userId: req.userId }, orderBy: { createdAt: "desc" } }));
  });

  router.post("/reports", async (req: AuthRequest, res: Response) => {
    const body = z.object({ reportedId: z.string(), reason: z.string().min(3).max(80), details: z.string().max(500).optional() }).safeParse(req.body);
    if (!body.success || !req.userId) return res.status(400).json({ error: "Invalid report" });
    if (body.data.reportedId === req.userId) return res.status(400).json({ error: "Cannot report yourself" });
    const report = await prisma.userReport.create({ data: { reporterId: req.userId, ...body.data } });
    res.status(201).json({ id: report.id, status: report.status });
  });

  // Admin-only moderation and withdrawal queue.
  router.get("/admin/withdrawals", async (req: AuthRequest, res: Response) => {
    if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
    res.json(await prisma.withdrawal.findMany({
      where: { status: WithdrawalStatus.PENDING },
      include: { user: { select: { id: true, username: true, email: true } } },
      orderBy: { createdAt: "asc" }
    }));
  });

  router.post("/admin/withdrawals/:id/decision", async (req: AuthRequest, res: Response) => {
    if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
    const body = z.object({ decision: z.enum(["APPROVED", "REJECTED"]), note: z.string().max(300).optional() }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Invalid decision" });
    try {
      const result = await prisma.$transaction(async tx => {
        const item = await tx.withdrawal.findUnique({ where: { id: req.params.id } });
        if (!item || item.status !== WithdrawalStatus.PENDING) throw new Error("NOT_PENDING");
        if (body.data.decision === "REJECTED") {
          await tx.user.update({ where: { id: item.userId }, data: { diamonds: { increment: item.amount } } });
          await tx.walletLedger.create({ data: { userId: item.userId, type: LedgerType.ADJUSTMENT, amount: item.amount, note: "Withdrawal rejected; balance returned" } });
        }
        return tx.withdrawal.update({
          where: { id: item.id },
          data: { status: body.data.decision, adminNote: body.data.note }
        });
      });
      res.json(result);
    } catch (e) {
      if (e instanceof Error && e.message === "NOT_PENDING") return res.status(409).json({ error: "Withdrawal is not pending" });
      res.status(500).json({ error: "Could not update withdrawal" });
    }
  });

  router.get("/admin/reports", async (req: AuthRequest, res: Response) => {
    if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
    res.json(await prisma.userReport.findMany({
      where: { status: ReportStatus.OPEN },
      include: {
        reporter: { select: { id: true, username: true } },
        reported: { select: { id: true, username: true } }
      },
      orderBy: { createdAt: "asc" }
    }));
  });

  router.post("/admin/reports/:id/status", async (req: AuthRequest, res: Response) => {
    if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
    const body = z.object({ status: z.nativeEnum(ReportStatus) }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Invalid status" });
    const report = await prisma.userReport.update({ where: { id: req.params.id }, data: { status: body.data.status } });
    res.json(report);
  });


  // Room seating: a listener must claim a free, unlocked seat before publishing audio.
  router.get("/rooms/:id/seats", async (req, res) => {
    const room = await prisma.room.findUnique({ where: { id: req.params.id }, select: { id: true, status: true } });
    if (!room || room.status !== "OPEN") return res.status(404).json({ error: "Room unavailable" });
    let seats = await prisma.roomSeat.findMany({ where: { roomId: room.id }, include: { user: { select: { id: true, username: true, avatarUrl: true } } }, orderBy: { seatNo: "asc" } });
    if (seats.length === 0) {
      await prisma.roomSeat.createMany({ data: Array.from({ length: 8 }, (_, i) => ({ roomId: room.id, seatNo: i + 1 })) });
      seats = await prisma.roomSeat.findMany({ where: { roomId: room.id }, include: { user: { select: { id: true, username: true, avatarUrl: true } } }, orderBy: { seatNo: "asc" } });
    }
    res.json(seats);
  });

  router.post("/rooms/:id/seats/:seatNo/claim", async (req: AuthRequest, res: Response) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const seatNo = Number(req.params.seatNo);
    if (!Number.isInteger(seatNo) || seatNo < 1 || seatNo > 8) return res.status(400).json({ error: "Invalid seat" });
    const room = await prisma.room.findUnique({ where: { id: req.params.id } });
    if (!room || room.status !== "OPEN") return res.status(404).json({ error: "Room unavailable" });
    try {
      const seat = await prisma.$transaction(async tx => {
        const existing = await tx.roomSeat.findFirst({ where: { roomId: room.id, userId: req.userId } });
        if (existing && existing.seatNo !== seatNo) throw new Error("ALREADY_SEATED");
        const target = await tx.roomSeat.findUnique({ where: { roomId_seatNo: { roomId: room.id, seatNo } } });
        if (!target) throw new Error("NO_SEAT");
        if (target.isLocked) throw new Error("SEAT_LOCKED");
        if (target.userId === req.userId) return target;
        if (target.userId) throw new Error("SEAT_TAKEN");
        const claimed = await tx.roomSeat.updateMany({ where: { id: target.id, userId: null, isLocked: false }, data: { userId: req.userId } });
        if (claimed.count !== 1) throw new Error("SEAT_TAKEN");
        return tx.roomSeat.findUniqueOrThrow({ where: { id: target.id } });
      }, { isolationLevel: "Serializable" });
      io?.to(room.id).emit("room:seats_changed", { action: "claimed", seatNo, userId: req.userId });
      res.json(seat);
    } catch (e) {
      const code = e instanceof Error ? e.message : "FAILED";
      const prismaCode = (e as { code?: string })?.code;
      const messages: Record<string, string> = { ALREADY_SEATED: "You already have a seat", NO_SEAT: "Seat not found", SEAT_LOCKED: "Seat is locked", SEAT_TAKEN: "Seat is occupied" };
      const conflict = ["ALREADY_SEATED", "NO_SEAT", "SEAT_LOCKED", "SEAT_TAKEN"].includes(code) || prismaCode === "P2034" || prismaCode === "P2002";
      res.status(conflict ? 409 : 500).json({ error: messages[code] || (conflict ? "Seat changed. Refresh and try again." : "Could not claim seat") });
    }
  });

  router.delete("/rooms/:id/seats/mine", async (req: AuthRequest, res: Response) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const seat = await prisma.roomSeat.findFirst({ where: { roomId: req.params.id, userId: req.userId } });
    if (!seat) return res.status(404).json({ error: "You do not have a seat" });
    await prisma.roomSeat.update({ where: { id: seat.id }, data: { userId: null, isMuted: false } });
    io?.to(req.params.id).emit("room:seats_changed", { action: "released", seatNo: seat.seatNo, userId: req.userId });
    res.json({ ok: true });
  });

  router.patch("/rooms/:id/seats/:seatNo/lock", async (req: AuthRequest, res: Response) => {
    const room = await prisma.room.findUnique({ where: { id: req.params.id } });
    if (!room) return res.status(404).json({ error: "Room not found" });
    if (room.ownerId !== req.userId && req.role !== "ADMIN") return res.status(403).json({ error: "Only the host can manage seats" });
    const seatNo = Number(req.params.seatNo);
    const body = z.object({ locked: z.boolean() }).safeParse(req.body);
    if (!Number.isInteger(seatNo) || seatNo < 1 || seatNo > 8 || !body.success) return res.status(400).json({ error: "Invalid seat update" });
    const current = await prisma.roomSeat.findUnique({ where: { roomId_seatNo: { roomId: room.id, seatNo } } });
    if (!current) return res.status(404).json({ error: "Seat not found" });
    if (body.data.locked && current.userId) return res.status(409).json({ error: "Remove the speaker from this seat before locking it" });
    const changed = await prisma.roomSeat.updateMany({
      where: { id: current.id, userId: null, isLocked: current.isLocked },
      data: { isLocked: body.data.locked }
    });
    if (changed.count !== 1) return res.status(409).json({ error: "Seat changed. Refresh and try again." });
    const seat = await prisma.roomSeat.findUniqueOrThrow({ where: { id: current.id } });
    io?.to(room.id).emit("room:seats_changed", { action: body.data.locked ? "locked" : "unlocked", seatNo });
    res.json(seat);
  });

  // Host moderation: remove a speaker from LiveKit and release their stage seat.
  router.post("/rooms/:id/stage/:userId/remove", async (req: AuthRequest, res: Response) => {
    const room = await prisma.room.findUnique({ where: { id: req.params.id } });
    if (!room || room.status !== "OPEN") return res.status(404).json({ error: "Room unavailable" });
    if (room.ownerId !== req.userId && req.role !== "ADMIN") return res.status(403).json({ error: "Only the host can remove speakers" });
    if (req.params.userId === room.ownerId) return res.status(400).json({ error: "The host cannot remove themselves" });
    const seat = await prisma.roomSeat.findFirst({ where: { roomId: room.id, userId: req.params.userId } });
    if (!seat) return res.status(404).json({ error: "Speaker is not on stage" });
    const livekitUrl = process.env.LIVEKIT_URL;
    const apiKey = process.env.LIVEKIT_API_KEY;
    const apiSecret = process.env.LIVEKIT_API_SECRET;
    if (!livekitUrl || !apiKey || !apiSecret) return res.status(503).json({ error: "Voice moderation is not configured" });
    try {
      const service = new RoomServiceClient(livekitUrl, apiKey, apiSecret);
      try { await service.removeParticipant(room.id, req.params.userId); } catch (e) {
        const message = e instanceof Error ? e.message : "";
        if (!/not found|participant.*exist/i.test(message)) throw e;
      }
      await prisma.roomSeat.update({ where: { id: seat.id }, data: { userId: null, isMuted: false } });
      io?.to(room.id).emit("room:stage_removed", { userId: req.params.userId, seatNo: seat.seatNo });
      io?.to(room.id).emit("room:seats_changed", { action: "removed", seatNo: seat.seatNo, userId: req.params.userId });
      return res.json({ ok: true });
    } catch {
      return res.status(502).json({ error: "Could not remove speaker from the voice server" });
    }
  });


  router.post("/admin/users/:id/role", async (req: AuthRequest, res: Response) => {
    if (req.role !== "ADMIN") return res.status(403).json({ error: "Admin access required" });
    const body = z.object({ role: z.enum(["USER", "HOST", "AGENT", "ADMIN"]) }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Invalid role" });
    const user = await prisma.user.update({ where: { id: req.params.id }, data: { role: body.data.role }, select: { id: true, username: true, role: true } });
    res.json(user);
  });

  // Agency owner and host membership workflow.
  router.post("/agencies", async (req: AuthRequest, res: Response) => {
    if (!req.userId || (req.role !== "AGENT" && req.role !== "ADMIN")) return res.status(403).json({ error: "Agency accounts only" });
    const body = z.object({ name: z.string().min(3).max(60), code: z.string().min(5).max(16).regex(/^[A-Z0-9]+$/) }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Agency name and uppercase invite code are required" });
    try {
      const agency = await prisma.agency.create({ data: { ...body.data, ownerId: req.userId, members: { connect: { id: req.userId } } } });
      res.status(201).json(agency);
    } catch { res.status(409).json({ error: "You already own an agency or this code is taken" }); }
  });

  router.post("/agencies/join", async (req: AuthRequest, res: Response) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const body = z.object({ code: z.string().min(5).max(16) }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Invalid invite code" });
    const agency = await prisma.agency.findUnique({ where: { code: body.data.code.toUpperCase() } });
    if (!agency) return res.status(404).json({ error: "Agency not found" });
    if (agency.ownerId === req.userId) return res.status(400).json({ error: "You own this agency" });
    await prisma.user.update({ where: { id: req.userId }, data: { agentId: agency.id, role: "HOST" } });
    res.json({ ok: true, agency: { id: agency.id, name: agency.name, code: agency.code } });
  });

  router.get("/agencies/mine", async (req: AuthRequest, res: Response) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const owned = await prisma.agency.findUnique({ where: { ownerId: req.userId }, include: { members: { select: { id: true, username: true, role: true, createdAt: true } } } });
    if (owned) return res.json({ agency: owned, isOwner: true });
    const member = await prisma.user.findUnique({ where: { id: req.userId }, include: { agent: { include: { owner: { select: { username: true } } } } } });
    if (!member?.agent) return res.json({ agency: null, isOwner: false });
    return res.json({ agency: { id: member.agent.id, name: member.agent.name, code: member.agent.code, owner: member.agent.owner }, isOwner: false });
  });

  // v12: public profile lookup and editable current-user profile.
  router.get("/users/search", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const q = String(req.query.q || "").trim();
    if (q.length < 2) return res.json([]);
    const users = await prisma.user.findMany({
      where: { id: { not: req.userId }, OR: [
        { username: { contains: q, mode: "insensitive" } },
        { displayName: { contains: q, mode: "insensitive" } }
      ] }, take: 25, orderBy: { username: "asc" },
      select: { id: true, username: true, displayName: true, avatarUrl: true, bio: true, vipLevel: true }
    });
    res.json(users);
  });

  router.get("/users/:id/profile", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const user = await prisma.user.findUnique({ where: { id: req.params.id },
      select: { id: true, username: true, displayName: true, avatarUrl: true, bio: true, vipLevel: true, createdAt: true, _count: { select: { friendships: true } } } });
    if (!user) return res.status(404).json({ error: "User not found" });
    const friendship = await prisma.friend.findUnique({ where: { userId_friendId: { userId: req.userId, friendId: user.id } } });
    const outgoing = await prisma.friendRequest.findFirst({ where: { senderId: req.userId, receiverId: user.id, status: "PENDING" } });
    const incoming = await prisma.friendRequest.findFirst({ where: { senderId: user.id, receiverId: req.userId, status: "PENDING" } });
    res.json({ ...user, isFriend: !!friendship, requestSent: !!outgoing, requestReceived: !!incoming });
  });

  router.patch("/me/profile", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const body = z.object({ displayName: z.string().trim().min(2).max(32), bio: z.string().max(160).optional(), avatarUrl: z.string().url().max(500).nullable().optional() }).safeParse(req.body);
    if (!body.success) return res.status(400).json({ error: "Name must be 2–32 characters and bio at most 160 characters" });
    const user = await prisma.user.update({ where: { id: req.userId }, data: body.data, select: { id: true, username: true, displayName: true, avatarUrl: true, bio: true, email: true, coins: true, diamonds: true, vipLevel: true } });
    res.json(user);
  });

  router.post("/friends/requests", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const body = z.object({ userId: z.string().min(1) }).safeParse(req.body);
    if (!body.success || body.data.userId === req.userId) return res.status(400).json({ error: "Invalid friend request" });
    const target = await prisma.user.findUnique({ where: { id: body.data.userId }, select: { id: true } });
    if (!target) return res.status(404).json({ error: "User not found" });
    const existingFriend = await prisma.friend.findUnique({ where: { userId_friendId: { userId: req.userId, friendId: target.id } } });
    if (existingFriend) return res.status(409).json({ error: "Already friends" });
    const reverse = await prisma.friendRequest.findFirst({ where: { senderId: target.id, receiverId: req.userId, status: "PENDING" } });
    if (reverse) return res.status(409).json({ error: "This user already sent you a request" });
    try {
      const request = await prisma.friendRequest.upsert({ where: { senderId_receiverId: { senderId: req.userId, receiverId: target.id } }, create: { senderId: req.userId, receiverId: target.id }, update: { status: "PENDING" } });
      res.status(201).json(request);
    } catch { res.status(409).json({ error: "A request already exists" }); }
  });

  router.get("/friends", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const rows = await prisma.friend.findMany({ where: { userId: req.userId }, include: { friend: { select: { id: true, username: true, displayName: true, avatarUrl: true, bio: true, vipLevel: true } } }, orderBy: { createdAt: "desc" } });
    res.json(rows.map(row => row.friend));
  });

  router.get("/friends/requests", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const [incoming, outgoing] = await Promise.all([
      prisma.friendRequest.findMany({ where: { receiverId: req.userId, status: "PENDING" }, include: { sender: { select: { id: true, username: true, displayName: true, avatarUrl: true, bio: true } } }, orderBy: { createdAt: "desc" } }),
      prisma.friendRequest.findMany({ where: { senderId: req.userId, status: "PENDING" }, include: { receiver: { select: { id: true, username: true, displayName: true, avatarUrl: true } } }, orderBy: { createdAt: "desc" } })
    ]);
    res.json({ incoming, outgoing });
  });

  router.post("/friends/requests/:id/accept", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    try {
      const result = await prisma.$transaction(async tx => {
        const request = await tx.friendRequest.findUnique({ where: { id: req.params.id } });
        if (!request || request.receiverId !== req.userId || request.status !== "PENDING") throw new Error("REQUEST_UNAVAILABLE");
        await tx.friendRequest.update({ where: { id: request.id }, data: { status: "ACCEPTED" } });
        await tx.friend.createMany({ data: [{ userId: request.senderId, friendId: request.receiverId }, { userId: request.receiverId, friendId: request.senderId }], skipDuplicates: true });
        return { ok: true };
      });
      res.json(result);
    } catch { res.status(409).json({ error: "Friend request is no longer available" }); }
  });

  router.post("/friends/requests/:id/decline", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    const request = await prisma.friendRequest.findUnique({ where: { id: req.params.id } });
    if (!request || request.receiverId !== req.userId || request.status !== "PENDING") return res.status(404).json({ error: "Request not found" });
    await prisma.friendRequest.update({ where: { id: request.id }, data: { status: "DECLINED" } });
    res.json({ ok: true });
  });

  router.delete("/friends/:id", async (req: AuthRequest, res) => {
    if (!req.userId) return res.status(401).json({ error: "Authentication required" });
    await prisma.friend.deleteMany({ where: { OR: [
      { userId: req.userId, friendId: req.params.id }, { userId: req.params.id, friendId: req.userId }
    ] } });
    res.json({ ok: true });
  });

  return router;
}
