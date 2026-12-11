#!/usr/bin/env bash
# =============================================================
# OikusNexus — m05.sh  (Milestone 5, patched)
# Verify + walk-in + approve/deny + ENTER + checkin/out + WebSocket
# Fixes findings #2 (audit-in-tx), #3 (single-use), #4 (enteredAt)
# Run from oikusnexus/ root:  chmod +x m05.sh && ./m05.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/passes/passes.service.ts" ]; then
  echo "Run from oikusnexus/ root; M4 first." >&2; exit 1
fi

echo "→ M5: verify + walk-in + enter + WebSocket (patched)"

# ── Deps ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/package.json";
const j = JSON.parse(fs.readFileSync(p, "utf8"));
j.dependencies = j.dependencies || {};
j.dependencies["@nestjs/websockets"] = "^10.4.4";
j.dependencies["@nestjs/platform-socket.io"] = "^10.4.4";
j.dependencies["socket.io"] = "^4.7.5";
j.devDependencies = j.devDependencies || {};
j.devDependencies["socket.io-client"] = "^4.7.5";
fs.writeFileSync(p, JSON.stringify(j, null, 2) + "\n");
JS

# ── Shared types ──
cat > packages/shared/src/visit.ts <<'EOF'
export interface VisitEvent {
  visitId: string; unitId: string; visitorName: string;
  photoUrl?: string | null;
  approvalStatus: "PENDING" | "APPROVED" | "DENIED" | "NO_RESPONSE";
  checkInAt: string; enteredAt: string | null; checkOutAt: string | null;
}
EOF
grep -q '"./visit"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./visit";' >> packages/shared/src/index.ts

# ── Notifications ──
mkdir -p apps/api/src/notifications/adapters

cat > apps/api/src/notifications/types.ts <<'EOF'
export interface NotificationPayload { title: string; body: string; data?: Record<string, string>; }
export interface NotificationAdapter { send(userId: string, payload: NotificationPayload): Promise<void>; }
EOF

cat > apps/api/src/notifications/adapters/console.adapter.ts <<'EOF'
import { Logger } from "@nestjs/common";
import type { NotificationAdapter, NotificationPayload } from "../types";
export class ConsoleNotificationAdapter implements NotificationAdapter {
  private readonly log = new Logger("Notif[console]");
  async send(userId: string, p: NotificationPayload): Promise<void> {
    this.log.log(`→ user ${userId} | ${p.title} — ${p.body}`);
  }
}
EOF

cat > apps/api/src/notifications/notifications.service.ts <<'EOF'
import { Injectable, Logger } from "@nestjs/common";
import { ConsoleNotificationAdapter } from "./adapters/console.adapter";
import type { NotificationPayload } from "./types";

@Injectable()
export class NotificationsService {
  private readonly log = new Logger(NotificationsService.name);
  private readonly adapter = new ConsoleNotificationAdapter();

  async notifyUser(userId: string, payload: NotificationPayload): Promise<void> {
    try { await this.adapter.send(userId, payload); }
    catch (e) { this.log.error(`notifyUser(${userId}) failed: ${(e as Error).message}`); }
  }
  async notifyMany(userIds: string[], payload: NotificationPayload): Promise<void> {
    await Promise.all(userIds.map((id) => this.notifyUser(id, payload)));
  }
}
EOF

cat > apps/api/src/notifications/notifications.module.ts <<'EOF'
import { Global, Module } from "@nestjs/common";
import { NotificationsService } from "./notifications.service";
@Global()
@Module({ providers: [NotificationsService], exports: [NotificationsService] })
export class NotificationsModule {}
EOF

# ── WebSocket gateway ──
mkdir -p apps/api/src/visits/dto

cat > apps/api/src/visits/visits.gateway.ts <<'EOF'
import { Logger } from "@nestjs/common";
import { OnGatewayConnection, OnGatewayDisconnect, WebSocketGateway, WebSocketServer } from "@nestjs/websockets";
import { JwtService } from "@nestjs/jwt";
import type { Server, Socket } from "socket.io";

@WebSocketGateway({ cors: { origin: "*" } })
export class VisitsGateway implements OnGatewayConnection, OnGatewayDisconnect {
  private readonly log = new Logger(VisitsGateway.name);
  @WebSocketServer() server!: Server;

  constructor(private readonly jwt: JwtService) {}

  async handleConnection(client: Socket): Promise<void> {
    const token: string | undefined =
      (client.handshake.auth?.token as string | undefined) ??
      (client.handshake.headers.authorization?.replace(/^Bearer\s+/i, "") as string | undefined);
    if (!token) { client.disconnect(); return; }
    try {
      const payload = await this.jwt.verifyAsync(token, { secret: process.env.JWT_ACCESS_SECRET });
      client.data.user = { userId: payload.sub, estateId: payload.estateId, role: payload.role };
      if (payload.estateId) await client.join(`estate:${payload.estateId}`);
      if (payload.sub) await client.join(`user:${payload.sub}`);
    } catch { client.disconnect(); }
  }
  handleDisconnect() {}

  emitToUser(userId: string, event: string, payload: unknown): void {
    this.server?.to(`user:${userId}`).emit(event, payload);
  }
  emitToEstate(estateId: string, event: string, payload: unknown): void {
    this.server?.to(`estate:${estateId}`).emit(event, payload);
  }
}
EOF

# ── DTOs ──
cat > apps/api/src/visits/dto/walkin.dto.ts <<'EOF'
import { IsOptional, IsString, IsUUID, Length } from "class-validator";
export class WalkinDto {
  @IsUUID() unitId!: string;
  @IsString() @Length(1, 120) visitorName!: string;
  @IsOptional() @IsString() phone?: string;
  @IsOptional() @IsString() @Length(0, 300) purpose?: string;
  @IsOptional() @IsString() photoUrl?: string;
  @IsOptional() @IsString() @Length(0, 20) vehiclePlate?: string;
}
EOF

cat > apps/api/src/visits/dto/checkin.dto.ts <<'EOF'
import { IsOptional, IsString, IsUUID, Length } from "class-validator";
export class CheckinDto {
  @IsOptional() @IsUUID() passId?: string;
  @IsOptional() @IsString() @Length(6, 6) code?: string;
  @IsOptional() @IsString() vehiclePlate?: string;
}
EOF

# ── Visits service (patched: audit-in-tx + single-use + enteredAt + /enter) ──
cat > apps/api/src/visits/visits.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "./visits.gateway";
import { WalkinDto } from "./dto/walkin.dto";
import { CheckinDto } from "./dto/checkin.dto";

@Injectable()
export class VisitsService {
  constructor(
    private gateway: VisitsGateway,
    private notify: NotificationsService
  ) {}

  // ── Walk-in: audit-in-transaction; enteredAt stays NULL until guard confirms entry ──
  async walkin(estateId: string, guardId: string, dto: WalkinDto, ip: string) {
    const unit = await withTenant(estateId, (tx) =>
      tx.unit.findFirst({ where: { id: dto.unitId, estateId, deletedAt: null } })
    );
    if (!unit) throw new NotFoundException("Unit not found");

    const members = await withTenant(estateId, (tx) =>
      tx.householdMember.findMany({ where: { unitId: dto.unitId, estateId } })
    );
    if (members.length === 0) throw new BadRequestException("No residents on this unit");
    const owner = members.find((m) => m.relationship === "owner") ?? members[0];

    const visit = await withTenant(estateId, async (tx) => {
      const v = await tx.visitLog.create({
        data: {
          estateId, unitId: dto.unitId,
          visitorName: dto.visitorName, phone: dto.phone, photoUrl: dto.photoUrl,
          purpose: dto.purpose, hostUserId: owner.userId, vehiclePlate: dto.vehiclePlate,
          loggedBy: guardId, approvalStatus: "PENDING", checkInAt: new Date()
        }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: guardId, actorRole: "GUARD",
          action: "WALKIN_LOGGED", entityType: "VisitLog", entityId: v.id,
          after: { visitorName: v.visitorName, unitId: v.unitId }, ip
        }
      });
      return v;
    });

    const ev = {
      visitId: visit.id, unitId: visit.unitId, visitorName: visit.visitorName,
      photoUrl: visit.photoUrl, approvalStatus: visit.approvalStatus,
      checkInAt: visit.checkInAt.toISOString(), enteredAt: null, checkOutAt: null
    };
    for (const m of members) {
      this.gateway.emitToUser(m.userId, "visit:pending", ev);
      this.notify.notifyUser(m.userId, {
        title: "Visitor at the gate",
        body: dto.visitorName + " is at " + unit.displayName,
        data: { visitId: visit.id, type: "walkin" }
      }).catch(() => {});
    }
    return visit;
  }

  async approve(estateId: string, userId: string, visitId: string, ip: string) {
    return this.respond(estateId, userId, visitId, "APPROVED", ip);
  }
  async deny(estateId: string, userId: string, visitId: string, ip: string) {
    return this.respond(estateId, userId, visitId, "DENIED", ip);
  }

  private async respond(estateId: string, userId: string, visitId: string, to: "APPROVED" | "DENIED", ip: string) {
    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.findFirst({ where: { id: visitId, estateId } })
    );
    if (!visit) throw new NotFoundException("Visit not found");
    if (visit.approvalStatus !== "PENDING") throw new BadRequestException("Visit already " + visit.approvalStatus);

    const m = await withTenant(estateId, (tx) =>
      tx.householdMember.findUnique({ where: { userId_unitId: { userId, unitId: visit.unitId } } })
    );
    if (!m) throw new ForbiddenException("Not your unit");
    const perms = (m.permissions as any) ?? {};
    if (perms.approveWalkin === false) throw new ForbiddenException("No permission to approve");

    const updated = await withTenant(estateId, async (tx) => {
      const u = await tx.visitLog.update({
        where: { id: visitId },
        data: { approvalStatus: to, approvalRespondedAt: new Date() }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: userId, actorRole: "RESIDENT",
          action: to === "APPROVED" ? "VISIT_APPROVED" : "VISIT_DENIED",
          entityType: "VisitLog", entityId: visitId, ip
        }
      });
      return u;
    });

    this.gateway.emitToEstate(estateId, to === "APPROVED" ? "visit:approved" : "visit:denied", {
      visitId: updated.id, approvalStatus: updated.approvalStatus, respondedBy: userId
    });
    return updated;
  }

  // ── Enter: NEW endpoint, separates approval from physical entry ──
  async enter(estateId: string, guardId: string, visitId: string, ip: string) {
    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.findFirst({ where: { id: visitId, estateId } })
    );
    if (!visit) throw new NotFoundException("Visit not found");
    if (visit.approvalStatus !== "APPROVED") {
      throw new BadRequestException("Cannot enter: visitor is " + visit.approvalStatus);
    }
    if (visit.enteredAt) return { ok: true, alreadyEntered: true, visit };

    const updated = await withTenant(estateId, async (tx) => {
      const u = await tx.visitLog.update({
        where: { id: visitId },
        data: { enteredAt: new Date() }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: guardId, actorRole: "GUARD",
          action: "VISIT_ENTERED", entityType: "VisitLog", entityId: visitId, ip
        }
      });
      return u;
    });

    this.gateway.emitToEstate(estateId, "visit:entered", {
      visitId: updated.id, unitId: updated.unitId,
      enteredAt: updated.enteredAt!.toISOString()
    });
    if (updated.hostUserId) {
      this.notify.notifyUser(updated.hostUserId, {
        title: "Your guest has entered",
        body: updated.visitorName + " is inside",
        data: { type: "guest_entered", visitId: updated.id }
      }).catch(() => {});
    }
    return { ok: true, visit: updated };
  }

  // ── Check-in pass: single-use enforced by DB unique index; audit-in-tx ──
  async checkinPass(estateId: string, guardId: string, dto: CheckinDto, ip: string) {
    if (!dto.passId && !dto.code) throw new BadRequestException("Provide passId or code");
    const pass = await withTenant(estateId, (tx) => {
      if (dto.passId) return tx.guestPass.findFirst({ where: { id: dto.passId, estateId } });
      return tx.guestPass.findFirst({ where: { estateId, code: dto.code } });
    });
    if (!pass) throw new NotFoundException("Pass not found");
    const now = new Date();
    if (pass.status !== "ACTIVE") throw new BadRequestException("Pass " + pass.status.toLowerCase());
    if (now < pass.validFrom) throw new BadRequestException("Pass not yet valid");
    if (now > pass.validTo) throw new BadRequestException("Pass expired");

    // Idempotent: return the visit if this pass was already checked in
    const existing = await withTenant(estateId, (tx) =>
      tx.visitLog.findFirst({ where: { passId: pass.id, estateId } })
    );
    if (existing) return { ok: true, alreadyCheckedIn: true, visit: existing };

    try {
      const visit = await withTenant(estateId, async (tx) => {
        const v = await tx.visitLog.create({
          data: {
            estateId, unitId: pass.unitId, visitorName: pass.guestName, purpose: pass.purpose,
            hostUserId: pass.createdBy, passId: pass.id, vehiclePlate: dto.vehiclePlate,
            loggedBy: guardId, approvalStatus: "APPROVED",
            approvalRespondedAt: now, checkInAt: now, enteredAt: now
          }
        });
        await tx.auditLog.create({
          data: {
            estateId, actorId: guardId, actorRole: "GUARD",
            action: "PASS_CHECKED_IN", entityType: "VisitLog", entityId: v.id,
            after: { passId: pass.id }, ip
          }
        });
        return v;
      });

      this.gateway.emitToEstate(estateId, "visit:checked_in", {
        visitId: visit.id, passId: pass.id, visitorName: visit.visitorName,
        unitId: visit.unitId, checkInAt: visit.checkInAt.toISOString()
      });
      if (visit.hostUserId) {
        this.notify.notifyUser(visit.hostUserId, {
          title: "Your guest has arrived",
          body: visit.visitorName + " checked in",
          data: { type: "guest_has_arrived", visitId: visit.id }
        }).catch(() => {});
      }
      return visit;
    } catch (e: any) {
      // Unique index on passId caught a concurrent check-in
      if (e.code === "P2002" || (e.message && e.message.includes("one_time_pass_single_use"))) {
        const race = await withTenant(estateId, (tx) =>
          tx.visitLog.findFirst({ where: { passId: pass.id, estateId } })
        );
        if (race) return { ok: true, alreadyCheckedIn: true, visit: race };
      }
      throw e;
    }
  }

  // ── Check-out: audit-in-transaction ──
  async checkout(estateId: string, guardId: string, visitId: string, ip: string) {
    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.findFirst({ where: { id: visitId, estateId } })
    );
    if (!visit) throw new NotFoundException("Visit not found");
    if (visit.checkOutAt) return { ok: true, alreadyCheckedOut: true, visit };

    const updated = await withTenant(estateId, async (tx) => {
      const u = await tx.visitLog.update({
        where: { id: visitId },
        data: { checkOutAt: new Date() }
      });
      await tx.auditLog.create({
        data: {
          estateId, actorId: guardId, actorRole: "GUARD",
          action: "VISIT_CHECKED_OUT", entityType: "VisitLog", entityId: visitId, ip
        }
      });
      return u;
    });
    this.gateway.emitToEstate(estateId, "visit:checked_out", {
      visitId: updated.id, unitId: updated.unitId,
      checkOutAt: updated.checkOutAt!.toISOString()
    });
    if (updated.hostUserId) {
      this.notify.notifyUser(updated.hostUserId, {
        title: "Your guest has left",
        body: updated.visitorName + " checked out",
        data: { type: "guest_has_left", visitId: updated.id }
      }).catch(() => {});
    }
    return { ok: true, visit: updated };
  }

  // ── Inside-now: filter on enteredAt, not approvalStatus ──
  async insideNow(estateId: string) {
    return withTenant(estateId, (tx) =>
      tx.visitLog.findMany({
        where: { estateId, enteredAt: { not: null }, checkOutAt: null },
        orderBy: { enteredAt: "desc" }
      })
    );
  }
}
EOF

# ── Sweeper (unchanged) ──
cat > apps/api/src/visits/approval-sweeper.service.ts <<'EOF'
import { Injectable, Logger, OnModuleDestroy, OnModuleInit } from "@nestjs/common";
import { PrismaService } from "../common/prisma/prisma.service";
import { VisitsGateway } from "./visits.gateway";

@Injectable()
export class ApprovalSweeper implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(ApprovalSweeper.name);
  private handle: NodeJS.Timeout | null = null;
  constructor(private prisma: PrismaService, private gateway: VisitsGateway) {}
  onModuleInit(): void {
    const ms = Number(process.env.SWEEPER_INTERVAL_MS ?? 0);
    if (ms > 0) this.handle = setInterval(() => this.sweep().catch((e) => this.log.error(e.message)), ms);
  }
  onModuleDestroy(): void { if (this.handle) clearInterval(this.handle); }

  async sweep(): Promise<{ swept: number }> {
    const now = new Date();
    const estates = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.estate.findMany({ where: { deletedAt: null } });
    });
    let swept = 0;
    for (const estate of estates) {
      const settings = (estate.settings as any) ?? {};
      const timeout = Number(settings.approvalTimeoutSeconds ?? 120);
      const policy = settings.walkinPolicy ?? "guard_discretion";
      const cutoff = new Date(now.getTime() - timeout * 1000);
      const expired = await this.prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.visitLog.findMany({
          where: { estateId: estate.id, approvalStatus: "PENDING", createdAt: { lt: cutoff } }
        });
      });
      for (const v of expired) {
        let newStatus: "NO_RESPONSE" | "DENIED" | "APPROVED" = "NO_RESPONSE";
        if (policy === "auto_deny") newStatus = "DENIED";
        else if (policy === "auto_allow") newStatus = "APPROVED";
        await this.prisma.$transaction(async (tx) => {
          await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
          await tx.visitLog.update({
            where: { id: v.id },
            data: { approvalStatus: newStatus, approvalRespondedAt: now }
          });
        });
        this.gateway.emitToEstate(estate.id, "visit:timeout", { visitId: v.id, newStatus });
        swept++;
      }
    }
    return { swept };
  }
}
EOF

# ── Controller ──
cat > apps/api/src/visits/visits.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Post, Req } from "@nestjs/common";
import type { Request } from "express";
import { VisitsService } from "./visits.service";
import { WalkinDto } from "./dto/walkin.dto";
import { CheckinDto } from "./dto/checkin.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";

@Controller("visits")
export class VisitsController {
  constructor(private visits: VisitsService) {}

  @Roles("GUARD", "SUPERVISOR") @Post("walkin")
  walkin(@CurrentUser() u: AuthUser, @Body() dto: WalkinDto, @Req() req: Request) {
    return this.visits.walkin(requireEstate(u), u.userId, dto, req.ip ?? "");
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN") @Post(":id/approve")
  approve(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.visits.approve(requireEstate(u), u.userId, id, req.ip ?? "");
  }
  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN") @Post(":id/deny")
  deny(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.visits.deny(requireEstate(u), u.userId, id, req.ip ?? "");
  }
  @Roles("GUARD", "SUPERVISOR") @Post(":id/enter")
  enter(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.visits.enter(requireEstate(u), u.userId, id, req.ip ?? "");
  }
  @Roles("GUARD", "SUPERVISOR") @Post("checkin")
  checkin(@CurrentUser() u: AuthUser, @Body() dto: CheckinDto, @Req() req: Request) {
    return this.visits.checkinPass(requireEstate(u), u.userId, dto, req.ip ?? "");
  }
  @Roles("GUARD", "SUPERVISOR") @Post(":id/checkout")
  checkout(@CurrentUser() u: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.visits.checkout(requireEstate(u), u.userId, id, req.ip ?? "");
  }
  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Get("inside-now")
  insideNow(@CurrentUser() u: AuthUser) { return this.visits.insideNow(requireEstate(u)); }
}
EOF

cat > apps/api/src/visits/visits.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { JwtModule } from "@nestjs/jwt";
import { VisitsController } from "./visits.controller";
import { VisitsService } from "./visits.service";
import { VisitsGateway } from "./visits.gateway";
import { ApprovalSweeper } from "./approval-sweeper.service";
import { PassesModule } from "../passes/passes.module";
import { PrismaService } from "../common/prisma/prisma.service";
@Module({
  imports: [JwtModule.register({}), PassesModule],
  controllers: [VisitsController],
  providers: [VisitsService, VisitsGateway, ApprovalSweeper, PrismaService],
  exports: [VisitsGateway, ApprovalSweeper]
})
export class VisitsModule {}
EOF

# ── Register ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("VisitsModule")) {
  src = src.replace(
    'import { PassesModule } from "./passes/passes.module";',
    'import { PassesModule } from "./passes/passes.module";\nimport { VisitsModule } from "./visits/visits.module";\nimport { NotificationsModule } from "./notifications/notifications.module";'
  );
  src = src.replace("AuthModule, PassesModule]", "AuthModule, NotificationsModule, PassesModule, VisitsModule]");
  fs.writeFileSync(p, src);
}
JS

# ── Env ──
if ! grep -q "SWEEPER_INTERVAL_MS" .env.example; then
  echo "" >> .env.example
  echo "SWEEPER_INTERVAL_MS=0" >> .env.example
fi

# ── Tests: M5 covering the new flow ──
cat > apps/api/test/m05.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import type { AddressInfo } from "net";
import { io as ioClient, type Socket } from "socket.io-client";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication, prisma: PrismaService, jwt: JwtService;
let port: number, baseUrl: string;
let estateId: string, unitId: string;
let adminId: string, guardId: string, residentId: string;
let adminToken: string, guardToken: string, residentToken: string;

const sign = (sub: string, eId: string, role: string) =>
  jwt.sign({ sub, estateId: eId, role, jti: `t-${sub}-${Date.now()}-${Math.random()}` },
           { secret: process.env.JWT_ACCESS_SECRET!, expiresIn: "15m" });

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api/v1");
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.init();
  await app.listen(0);
  port = (app.getHttpServer().address() as AddressInfo).port;
  baseUrl = `http://localhost:${port}/api/v1`;
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });

  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const e = await tx.estate.create({ data: { name: "M5", slug: `m5-${now}`,
      settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion" } } });
    const u = await tx.unit.create({ data: { estateId: e.id, block: "A", label: "1", displayName: "A1" } });
    const adm = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349333000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const g = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349333000002", name: "Guard", role: "GUARD", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: e.id, phoneE164: "+2349333000003", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: e.id, userId: r.id, unitId: u.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    return { e: e.id, u: u.id, adm: adm.id, g: g.id, r: r.id };
  });
  estateId = c.e; unitId = c.u;
  adminId = c.adm; guardId = c.g; residentId = c.r;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  guardToken = sign(guardId, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
});

afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: estateId } });
  });
  await app.close();
});

function connectSocket(token: string): Promise<Socket> {
  return new Promise((resolve, reject) => {
    const s = ioClient(`http://localhost:${port}`, { auth: { token }, transports: ["websocket"], reconnection: false });
    s.once("connect", () => resolve(s));
    s.once("connect_error", reject);
  });
}
function waitEvent(s: Socket, ev: string, t = 2000) {
  return new Promise<any>((res, rej) => {
    const h = setTimeout(() => rej(new Error(`timeout: ${ev}`)), t);
    s.once(ev, (d) => { clearTimeout(h); res(d); });
  });
}

describe("M5 / Verify", () => {
  let passId: string, passCode: string, passQr: string;
  beforeAll(async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Ada",
              validFrom: new Date(Date.now() - 60000).toISOString(),
              validTo: new Date(Date.now() + 3600000).toISOString() }).expect(201);
    passId = r.body.id; passCode = r.body.code; passQr = r.body.qrPayload;
  });
  it("valid QR", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${guardToken}`).send({ qrPayload: passQr }).expect(201);
    expect(r.body.valid).toBe(true);
  });
  it("valid code", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${guardToken}`).send({ code: passCode }).expect(201);
    expect(r.body.valid).toBe(true);
  });
});

describe("M5 / Walk-in → approve → enter (fixes #2 + #4)", () => {
  it("approve does NOT stamp enteredAt; /enter stamps it", async () => {
    const s = await connectSocket(residentToken);
    try {
      const pend = waitEvent(s, "visit:pending", 2000);
      const appr = waitEvent(s, "visit:approved", 2000);
      const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
        .set("Authorization", `Bearer ${guardToken}`)
        .send({ unitId, visitorName: "Kwame", purpose: "Courier",
                photoUrl: "https://x.y/z.jpg" }).expect(201);
      expect((await pend).visitId).toBe(w.body.id);
      expect(w.body.enteredAt).toBeNull();

      await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
        .set("Authorization", `Bearer ${residentToken}`).expect(201);
      await appr;

      // After approval, still not entered
      const afterApprove = await prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
        return tx.visitLog.findUnique({ where: { id: w.body.id } });
      });
      expect(afterApprove?.approvalStatus).toBe("APPROVED");
      expect(afterApprove?.enteredAt).toBeNull();

      // inside-now must NOT include them
      const insideBefore = await request(app.getHttpServer()).get("/api/v1/visits/inside-now")
        .set("Authorization", `Bearer ${guardToken}`).expect(200);
      expect(insideBefore.body.some((v: any) => v.id === w.body.id)).toBe(false);

      // Guard confirms entry
      const entered = await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/enter`)
        .set("Authorization", `Bearer ${guardToken}`).expect(201);
      expect(entered.body.visit.enteredAt).toBeTruthy();

      // Now they're inside
      const insideAfter = await request(app.getHttpServer()).get("/api/v1/visits/inside-now")
        .set("Authorization", `Bearer ${guardToken}`).expect(200);
      expect(insideAfter.body.some((v: any) => v.id === w.body.id)).toBe(true);
    } finally { s.disconnect(); }
  });

  it("cannot enter a PENDING visit", async () => {
    const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ unitId, visitorName: "Pending" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/enter`)
      .set("Authorization", `Bearer ${guardToken}`).expect(400);
  });

  it("enter is idempotent", async () => {
    const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ unitId, visitorName: "Idem" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/enter`)
      .set("Authorization", `Bearer ${guardToken}`).expect(201);
    const r2 = await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/enter`)
      .set("Authorization", `Bearer ${guardToken}`).expect(201);
    expect(r2.body.alreadyEntered).toBe(true);
  });
});

describe("M5 / One-time pass single-use (fixes #3)", () => {
  it("second check-in returns the original visit, not a second one", async () => {
    const p = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "SingleUse",
              validFrom: new Date(Date.now() - 60000).toISOString(),
              validTo: new Date(Date.now() + 3600000).toISOString() }).expect(201);

    const first = await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guardToken}`).send({ passId: p.body.id }).expect(201);
    const firstId = first.body.id;

    const second = await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guardToken}`).send({ passId: p.body.id }).expect(201);
    // Idempotent retry — same visit id, flagged alreadyCheckedIn
    expect(second.body.alreadyCheckedIn).toBe(true);
    expect(second.body.visit.id).toBe(firstId);

    // Prove only ONE VisitLog row exists for this pass
    const count = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.visitLog.count({ where: { passId: p.body.id } });
    });
    expect(count).toBe(1);
  });
});

describe("M5 / Checkout + audit-in-tx (fixes #2)", () => {
  it("checkout persists + audit row exists", async () => {
    const p = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Checkout",
              validFrom: new Date(Date.now() - 60000).toISOString(),
              validTo: new Date(Date.now() + 3600000).toISOString() }).expect(201);
    const ci = await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guardToken}`).send({ passId: p.body.id }).expect(201);

    const out = await request(app.getHttpServer()).post(`/api/v1/visits/${ci.body.id}/checkout`)
      .set("Authorization", `Bearer ${guardToken}`).expect(201);
    expect(out.body.visit.checkOutAt).toBeTruthy();

    const audit = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findFirst({
        where: { estateId, entityType: "VisitLog", entityId: ci.body.id,
                 action: "VISIT_CHECKED_OUT" }
      });
    });
    expect(audit).toBeTruthy();
  });

  it("visit and audit counts reconcile (proves atomicity)", async () => {
    // Every checkin that reached APPROVED should have a corresponding PASS_CHECKED_IN audit.
    // Every checkout should have a VISIT_CHECKED_OUT audit.
    const stats = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        checkins: await tx.visitLog.count({ where: { estateId, passId: { not: null } } }),
        auditCheckins: await tx.auditLog.count({ where: { estateId, action: "PASS_CHECKED_IN" } }),
        checkouts: await tx.visitLog.count({ where: { estateId, checkOutAt: { not: null } } }),
        auditCheckouts: await tx.auditLog.count({ where: { estateId, action: "VISIT_CHECKED_OUT" } })
      };
    });
    expect(stats.auditCheckins).toBe(stats.checkins);
    expect(stats.auditCheckouts).toBe(stats.checkouts);
  });
});
EOF

echo ""
echo "✅ m05.sh applied."
