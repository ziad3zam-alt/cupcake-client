import { PrismaClient, UserRole } from "@prisma/client";
import bcrypt from "bcryptjs";

const prisma = new PrismaClient();

async function main() {
  const passwordHash = await bcrypt.hash("Cupcake123!", 12);
  await prisma.user.upsert({
    where: { email: "demo@cupcake.app" },
    update: {},
    create: {
      username: "CupcakeDemo",
      email: "demo@cupcake.app",
      passwordHash,
      coins: 5000,
      role: UserRole.USER
    }
  });

  const gifts = [
    { name: "Rose", emoji: "🌹", coinCost: 10 },
    { name: "Coffee", emoji: "☕", coinCost: 30 },
    { name: "Cupcake", emoji: "🧁", coinCost: 50 },
    { name: "Crown", emoji: "👑", coinCost: 500 }
  ];
  for (const gift of gifts) {
    await prisma.gift.upsert({
      where: { id: gift.name.toLowerCase() },
      update: gift,
      create: { id: gift.name.toLowerCase(), ...gift }
    }).catch(async () => {
      const existing = await prisma.gift.findFirst({ where: { name: gift.name } });
      if (!existing) await prisma.gift.create({ data: gift });
    });
  }


  const vipPlans = [
    { level: 1, name: "VIP 1", priceCoins: 1000, durationDays: 30, benefits: "VIP badge and profile frame" },
    { level: 2, name: "VIP 2", priceCoins: 3000, durationDays: 30, benefits: "Exclusive badge, frame and room effects" },
    { level: 3, name: "VIP 3", priceCoins: 7000, durationDays: 30, benefits: "Premium badge, frame and special entrance" }
  ];
  for (const plan of vipPlans) {
    await prisma.vipPlan.upsert({ where: { level: plan.level }, update: plan, create: plan });
  }

  const user = await prisma.user.findUnique({ where: { email: "demo@cupcake.app" } });
  if (user) {
    const room = await prisma.room.findFirst({ where: { ownerId: user.id, title: "Cupcake Lounge" } });
    if (!room) await prisma.room.create({
      data: { title: "Cupcake Lounge", description: "Welcome to Cupcake voice lounge", ownerId: user.id }
    });
  }
}

main().finally(() => prisma.$disconnect());
