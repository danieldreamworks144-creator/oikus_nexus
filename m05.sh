#!/usr/bin/env bash
# =============================================================
# OikusNexus — m05.sh  (Milestone 5)
# Verify + walk-in + approve/deny + checkin/out + WebSocket
# Run from oikusnexus/ root:  chmod +x m05.sh && ./m05.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/src/passes/passes.service.ts" ]; then
  echo "Run from oikusnexus/ root; M4 first." >&2; exit 1
fi

echo "→ M5: verify + walk-in + WebSocket"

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

# ── Shared visit types ──
cat > packages/shared/src/visit.ts <<'EOF'
export interface WalkinPayload {
  unitId: string;
  visitorName: string;
  phone?: string;
  purpose?: string;
  photoUrl?: string;
  vehiclePlate?: string;
}
export interface VisitEvent {
  visitId: string;
  unitId: string;
  visitorName: string;
  photoUrl?: string | null;
  approvalStatus: "PENDING" | "APPROVED" | "DENIED" | "NO_RESPONSE";
  checkInAt: string;
  checkOutAt: string | null;
}
EOF
grep -q '"./visit"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./visit";' >> packages/shared/src/index.ts

# ── Notifications ──
mkdir -p apps/api/src/notifications/adapters

cat > apps/api/src/notifications/types.ts <<'EOF'
export interface NotificationPayload {
  title: string;
  body: string;
  data?: Record<string, string>;
}
export interface NotificationAdapter {
  send(userId: string, payload: NotificationPayload): Promise<void>;
}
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
import type { NotificationAdapter, NotificationPayload } from "./types";

@Injectable()
export class NotificationsService {
  private readonly log = new Logger(NotificationsService.name);
  private readonly adapter: NotificationAdapter = new ConsoleNotificationAdapter();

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

  handleDisconnect(client: Socket): void { }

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

# ── Visits service ──
cat > apps/api/src/visits/visits.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { NotificationsService } from "../notifications/notifications.service";
import { VisitsGateway } from "./visits.gateway";
import { WalkinDto } from "./dto/walkin.dto";
import { CheckinDto } from "./dto/checkin.dto";

@Injectable()
export class VisitsService {
  constructor(
    private gateway: VisitsGateway,
    private audit: AuditService,
    private notify: NotificationsService
  ) {}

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

    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.create({
        data: {
          estateId, unitId: dto.unitId,
          visitorName: dto.visitorName, phone: dto.phone, photoUrl: dto.photoUrl,
          purpose: dto.purpose, hostUserId: owner.userId, vehiclePlate: dto.vehiclePlate,
          loggedBy: guardId, approvalStatus: "PENDING", checkInAt: new Date()
        }
      })
    );

    const ev = {
      visitId: visit.id, unitId: visit.unitId, visitorName: visit.visitorName,
      photoUrl: visit.photoUrl, approvalStatus: visit.approvalStatus,
      checkInAt: visit.checkInAt.toISOString(), checkOutAt: null
    };
    for (const m of members) {
      this.gateway.emitToUser(m.userId, "visit:pending", ev);
      this.notify.notifyUser(m.userId, {
        title: "Visitor at the gate",
        body: `${dto.visitorName} is at ${unit.displayName}`,
        data: { visitId: visit.id, type: "walkin" }
      }).catch(() => {});
    }

    await this.audit.log({
      estateId, actorId: guardId, actorRole: "GUARD",
      action: "WALKIN_LOGGED", entityType: "VisitLog", entityId: visit.id,
      after: { visitorName: visit.visitorName, unitId: visit.unitId }, ip
    });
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
    if (visit.approvalStatus !== "PENDING") throw new BadRequestException(`Visit already ${visit.approvalStatus}`);

    const m = await withTenant(estateId, (tx) =>
      tx.householdMember.findUnique({ where: { userId_unitId: { userId, unitId: visit.unitId } } })
    );
    if (!m) throw new ForbiddenException("Not your unit");
    const perms = (m.permissions as any) ?? {};
    if (perms.approveWalkin === false) throw new ForbiddenException("No permission to approve");

    const updated = await withTenant(estateId, (tx) =>
      tx.visitLog.update({
        where: { id: visitId },
        data: { approvalStatus: to, approvalRespondedAt: new Date() }
      })
    );
    this.gateway.emitToEstate(estateId, to === "APPROVED" ? "visit:approved" : "visit:denied", {
      visitId: updated.id, approvalStatus: updated.approvalStatus, respondedBy: userId
    });
    await this.audit.log({
      estateId, actorId: userId, actorRole: "RESIDENT",
      action: to === "APPROVED" ? "VISIT_APPROVED" : "VISIT_DENIED",
      entityType: "VisitLog", entityId: visitId, ip
    });
    return updated;
  }

  async checkinPass(estateId: string, guardId: string, dto: CheckinDto, ip: string) {
    if (!dto.passId && !dto.code) throw new BadRequestException("Provide passId or code");
    const pass = await withTenant(estateId, (tx) => {
      if (dto.passId) return tx.guestPass.findFirst({ where: { id: dto.passId, estateId } });
      return tx.guestPass.findFirst({ where: { estateId, code: dto.code } });
    });
    if (!pass) throw new NotFoundException("Pass not found");
    const now = new Date();
    if (pass.status !== "ACTIVE") throw new BadRequestException(`Pass ${pass.status.toLowerCase()}`);
    if (now < pass.validFrom) throw new BadRequestException("Pass not yet valid");
    if (now > pass.validTo) throw new BadRequestException("Pass expired");

    if (pass.type === "ONE_TIME") {
      const existing = await withTenant(estateId, (tx) =>
        tx.visitLog.findFirst({ where: { passId: pass.id, estateId } })
      );
      if (existing) throw new BadRequestException("Pass already used");
    }

    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.create({
        data: {
          estateId, unitId: pass.unitId, visitorName: pass.guestName, purpose: pass.purpose,
          hostUserId: pass.createdBy, passId: pass.id, vehiclePlate: dto.vehiclePlate,
          loggedBy: guardId, approvalStatus: "APPROVED",
          approvalRespondedAt: now, checkInAt: now
        }
      })
    );
    this.gateway.emitToEstate(estateId, "visit:checked_in", {
      visitId: visit.id, passId: pass.id,
      visitorName: visit.visitorName, unitId: visit.unitId,
      checkInAt: visit.checkInAt.toISOString()
    });
    await this.audit.log({
      estateId, actorId: guardId, actorRole: "GUARD",
      action: "PASS_CHECKED_IN", entityType: "VisitLog", entityId: visit.id,
      after: { passId: pass.id }, ip
    });
    return visit;
  }

  async checkout(estateId: string, guardId: string, visitId: string, ip: string) {
    const visit = await withTenant(estateId, (tx) =>
      tx.visitLog.findFirst({ where: { id: visitId, estateId } })
    );
    if (!visit) throw new NotFoundException("Visit not found");
    if (visit.checkOutAt) return { ok: true, alreadyCheckedOut: true, visit };

    const updated = await withTenant(estateId, (tx) =>
      tx.visitLog.update({ where: { id: visitId }, data: { checkOutAt: new Date() } })
    );
    this.gateway.emitToEstate(estateId, "visit:checked_out", {
      visitId: updated.id, unitId: updated.unitId,
      checkOutAt: updated.checkOutAt!.toISOString()
    });
    await this.audit.log({
      estateId, actorId: guardId, actorRole: "GUARD",
      action: "VISIT_CHECKED_OUT", entityType: "VisitLog", entityId: visitId, ip
    });
    return { ok: true, visit: updated };
  }

  async insideNow(estateId: string) {
    return withTenant(estateId, (tx) =>
      tx.visitLog.findMany({
        where: { estateId, approvalStatus: "APPROVED", checkOutAt: null },
        orderBy: { checkInAt: "desc" }
      })
    );
  }
}
EOF

# ── Sweeper ──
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
    if (ms > 0) {
      this.handle = setInterval(() => this.sweep().catch((e) => this.log.error(e.message)), ms);
    }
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
      const policy: string = settings.walkinPolicy ?? "guard_discretion";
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

# ── Controller + module ──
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
import { AuditService } from "../common/audit/audit.service";
@Module({
  imports: [JwtModule.register({}), PassesModule],
  controllers: [VisitsController],
  providers: [VisitsService, VisitsGateway, ApprovalSweeper, PrismaService, AuditService],
  exports: [VisitsGateway, ApprovalSweeper]
})
export class VisitsModule {}
EOF

# ── Add verify to passes service + controller ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/passes/passes.service.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("async verify(")) {
  const addition = `
  async verify(estateId: string, dto: { qrPayload?: string; code?: string; passId?: string }) {
    let payload: any;
    if (dto.qrPayload) {
      const res = this.qr.verify(dto.qrPayload);
      if (!res.valid) return { valid: false, reason: res.reason ?? "bad_signature" };
      payload = res.payload;
    }
    const pass = await withTenant(estateId, (tx) => {
      if (dto.passId) return tx.guestPass.findFirst({ where: { id: dto.passId, estateId } });
      if (payload?.passId) return tx.guestPass.findFirst({ where: { id: payload.passId, estateId } });
      if (dto.code) return tx.guestPass.findFirst({ where: { estateId, code: dto.code } });
      return null;
    });
    if (!pass) return { valid: false, reason: "not_found" };
    const now = new Date();
    if (pass.status !== "ACTIVE") return { valid: false, reason: "revoked", pass };
    if (now < pass.validFrom) return { valid: false, reason: "not_yet_valid", pass };
    if (now > pass.validTo) return { valid: false, reason: "expired", pass };
    const unit = await withTenant(estateId, (tx) => tx.unit.findUnique({ where: { id: pass.unitId } }));
    return {
      valid: true, reason: null,
      pass: { id: pass.id, unitId: pass.unitId, guestName: pass.guestName,
              validFrom: pass.validFrom, validTo: pass.validTo,
              code: pass.code, status: pass.status, guestsCount: pass.guestsCount },
      unit: unit ? { id: unit.id, block: unit.block, label: unit.label, displayName: unit.displayName } : null
    };
  }
`;
  src = src.replace("  private withShareLinks(pass: any) {", addition + "\n  private withShareLinks(pass: any) {");
  fs.writeFileSync(p, src);
}
JS

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/passes/passes.controller.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("/verify")) {
  src = src.replace(
    'import { CreatePassDto } from "./dto/create-pass.dto";',
    'import { CreatePassDto } from "./dto/create-pass.dto";\nimport { VerifyPassDto } from "./dto/verify-pass.dto";'
  );
  src = src.replace(
    '  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR", "GUARD") @Get(":id")',
    `  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Post("verify")
  verify(@CurrentUser() user: AuthUser, @Body() dto: VerifyPassDto) {
    return this.passes.verify(requireEstate(user), dto);
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR", "GUARD") @Get(":id")`
  );
  fs.writeFileSync(p, src);
}
JS

# ── Register VisitsModule + NotificationsModule ──
cat > apps/api/src/app.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { APP_GUARD } from "@nestjs/core";
import { PassportModule } from "@nestjs/passport";
import { AuthModule } from "./auth/auth.module";
import { EstatesModule } from "./estates/estates.module";
import { UnitsModule } from "./units/units.module";
import { UsersModule } from "./users/users.module";
import { HouseholdsModule } from "./households/households.module";
import { MeModule } from "./me/me.module";
import { PassesModule } from "./passes/passes.module";
import { VisitsModule } from "./visits/visits.module";
import { NotificationsModule } from "./notifications/notifications.module";
import { JwtAuthGuard } from "./auth/guards/jwt-auth.guard";
import { RolesGuard } from "./auth/guards/roles.guard";
@Module({
  imports: [PassportModule.register({ defaultStrategy: "jwt" }),
            NotificationsModule,
            AuthModule, EstatesModule, UnitsModule, UsersModule,
            HouseholdsModule, MeModule, PassesModule, VisitsModule],
  providers: [
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: RolesGuard }
  ]
})
export class AppModule {}
EOF

# ── Prod guard for OTP_FIXED_CODE ──
cat > apps/api/src/main.ts <<'EOF'
import { NestFactory } from "@nestjs/core";
import { ValidationPipe } from "@nestjs/common";
import * as express from "express";
import { AppModule } from "./app.module";
async function bootstrap() {
  if (process.env.NODE_ENV === "production" && process.env.OTP_FIXED_CODE) {
    throw new Error("OTP_FIXED_CODE must not be set in production");
  }
  const app = await NestFactory.create(AppModule);
  app.setGlobalPrefix("api/v1");
  app.use(express.text({ type: ["text/csv", "text/plain"], limit: "4mb" }));
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.listen(process.env.PORT ?? 4000);
}
bootstrap();
EOF

# ── restore mocks in auth tests ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/auth/auth.spec.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("restoreAllMocks")) {
  src = src.replace(
    'import { describe, it, expect, beforeAll, afterAll, vi } from "vitest";',
    'import { describe, it, expect, beforeAll, afterAll, afterEach, vi } from "vitest";'
  );
  src = src.replace(
    'describe("Auth / OTP", () => {',
    'describe("Auth / OTP", () => {\n  afterEach(() => vi.restoreAllMocks());'
  );
  fs.writeFileSync(p, src);
}
JS

# ── env ──
if ! grep -q "SWEEPER_INTERVAL_MS" .env.example; then
  cat >> .env.example <<'EOF'

SWEEPER_INTERVAL_MS=0
EOF
fi

# ── Tests ──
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
let estateId: string, otherEstateId: string;
let adminId: string, guardId: string, residentId: string, otherResidentId: string;
let unitId: string, otherUnitId: string;
let adminToken: string, guardToken: string, residentToken: string, otherResidentToken: string;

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
    const a = await tx.estate.create({ data: { name: "M5", slug: `m5-${now}`,
      settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion" } } });
    const b = await tx.estate.create({ data: { name: "M5O", slug: `m5o-${now}`,
      settings: { approvalTimeoutSeconds: 120, walkinPolicy: "guard_discretion" } } });
    const uA = await tx.unit.create({ data: { estateId: a.id, block: "A", label: "1", displayName: "A1" } });
    const uB = await tx.unit.create({ data: { estateId: b.id, block: "B", label: "1", displayName: "B1" } });
    const adm = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349333000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const g = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349333000002", name: "Guard", role: "GUARD", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349333000003", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    const o = await tx.user.create({ data: { estateId: b.id, phoneE164: "+2349333000004", name: "O", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: a.id, userId: r.id, unitId: uA.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    await tx.householdMember.create({ data: { estateId: b.id, userId: o.id, unitId: uB.id } });
    return { a: a.id, b: b.id, uA: uA.id, uB: uB.id, adm: adm.id, g: g.id, r: r.id, o: o.id };
  });
  estateId = c.a; otherEstateId = c.b; unitId = c.uA; otherUnitId = c.uB;
  adminId = c.adm; guardId = c.g; residentId = c.r; otherResidentId = c.o;
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
  guardToken = sign(guardId, estateId, "GUARD");
  residentToken = sign(residentId, estateId, "RESIDENT");
  otherResidentToken = sign(otherResidentId, otherEstateId, "RESIDENT");
});

afterAll(async () => {
  await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    await tx.estate.deleteMany({ where: { id: { in: [estateId, otherEstateId] } } });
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
function waitEvent(sock: Socket, ev: string, t = 2000) {
  return new Promise<any>((res, rej) => {
    const h = setTimeout(() => rej(new Error(`timeout: ${ev}`)), t);
    sock.once(ev, (d) => { clearTimeout(h); res(d); });
  });
}

describe("M5 / verify", () => {
  let passId: string, passCode: string, passQr: string;
  beforeAll(async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Ada",
              validFrom: new Date(Date.now() - 60_000).toISOString(),
              validTo: new Date(Date.now() + 3_600_000).toISOString() }).expect(201);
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
  it("tampered QR", async () => {
    const r = await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ qrPayload: passQr.replace(/.$/, "X") }).expect(201);
    expect(r.body.valid).toBe(false);
  });
  it("revoked", async () => {
    await request(app.getHttpServer()).post(`/api/v1/passes/${passId}/revoke`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    const r = await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${guardToken}`).send({ qrPayload: passQr }).expect(201);
    expect(r.body.reason).toBe("revoked");
  });
  it("resident cannot verify", async () => {
    await request(app.getHttpServer()).post("/api/v1/passes/verify")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ code: "123456" }).expect(403);
  });
});

describe("M5 / Walk-in + WS", () => {
  it("resident gets visit:pending <2s then approves (A4)", async () => {
    const s = await connectSocket(residentToken);
    try {
      const pend = waitEvent(s, "visit:pending", 2000);
      const appr = waitEvent(s, "visit:approved", 2000);
      const t0 = Date.now();
      const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
        .set("Authorization", `Bearer ${guardToken}`)
        .send({ unitId, visitorName: "Kwame", purpose: "Courier",
                photoUrl: "https://x.y/z.jpg" }).expect(201);
      const ev = await pend;
      expect(Date.now() - t0).toBeLessThan(2000);
      expect(ev.visitId).toBe(w.body.id);
      expect(ev.photoUrl).toBe("https://x.y/z.jpg");
      await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
        .set("Authorization", `Bearer ${residentToken}`).expect(201);
      const ae = await appr;
      expect(ae.visitId).toBe(w.body.id);
    } finally { s.disconnect(); }
  });
  it("deny event", async () => {
    const s = await connectSocket(residentToken);
    try {
      const d = waitEvent(s, "visit:denied", 2000);
      const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
        .set("Authorization", `Bearer ${guardToken}`)
        .send({ unitId, visitorName: "X" }).expect(201);
      await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/deny`)
        .set("Authorization", `Bearer ${residentToken}`).expect(201);
      expect((await d).approvalStatus).toBe("DENIED");
    } finally { s.disconnect(); }
  });
  it("second approve fails", async () => {
    const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ unitId, visitorName: "Race" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
      .set("Authorization", `Bearer ${residentToken}`).expect(400);
  });
});

describe("M5 / checkin+checkout+inside-now (A7)", () => {
  it("full flow", async () => {
    const p = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "Family",
              validFrom: new Date(Date.now() - 60_000).toISOString(),
              validTo: new Date(Date.now() + 3_600_000).toISOString() }).expect(201);
    const ci = await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ passId: p.body.id, vehiclePlate: "LAG-123" }).expect(201);
    expect(ci.body.loggedBy).toBe(guardId);
    expect(ci.body.checkInAt).toBeTruthy();

    await request(app.getHttpServer()).post("/api/v1/visits/checkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ passId: p.body.id }).expect(400);

    const inside = await request(app.getHttpServer()).get("/api/v1/visits/inside-now")
      .set("Authorization", `Bearer ${guardToken}`).expect(200);
    expect(inside.body.some((v: any) => v.id === ci.body.id)).toBe(true);

    const out = await request(app.getHttpServer()).post(`/api/v1/visits/${ci.body.id}/checkout`)
      .set("Authorization", `Bearer ${guardToken}`).expect(201);
    expect(out.body.visit.checkOutAt).toBeTruthy();
  });
});

describe("M5 / RBAC + isolation", () => {
  it("resident cannot walkin", async () => {
    await request(app.getHttpServer()).post("/api/v1/visits/walkin")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, visitorName: "X" }).expect(403);
  });
  it("other estate cannot approve", async () => {
    const w = await request(app.getHttpServer()).post("/api/v1/visits/walkin")
      .set("Authorization", `Bearer ${guardToken}`)
      .send({ unitId, visitorName: "Iso" }).expect(201);
    await request(app.getHttpServer()).post(`/api/v1/visits/${w.body.id}/approve`)
      .set("Authorization", `Bearer ${otherResidentToken}`).expect(404);
  });
});
EOF

echo ""
echo "✅ m05.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api exec prisma generate"
echo "  pnpm --filter @oikusnexus/api test"
echo ""
echo "Expect 5+6+18+8+15 = 52 green."
