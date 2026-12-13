#!/usr/bin/env bash
# =============================================================
# OikusNexus — m04.sh  (Milestone 4, corrected)
# Guest passes: signed QR, share links, revocation, verify
# Fixes: verify() returns consistent type (no bare null escape
#        out of the withTenant callback).
# Prereq: oikusnexus-bootstrap.sh + m03.sh
# Run from oikusnexus/ root:  chmod +x m04.sh && ./m04.sh
# =============================================================
set -euo pipefail

if [ ! -d "apps/api/src/units" ]; then
  echo "m03 must be applied first (Run from oikusnexus/ root)." >&2
  exit 1
fi

if [ -d "apps/api/src/passes" ]; then
  echo "apps/api/src/passes/ already exists — you may have run m05 before m04. Delete the folder and re-run m04." >&2
  exit 1
fi

echo "→ M4: guest passes"

# ── 1. Shared payload type ──
cat > packages/shared/src/pass.ts <<'EOF'
export interface PassPayload {
  v: 1; pid: string; eid: string; uid: string;
  from: string; to: string; code: string; n: string;
}
EOF
grep -q '"./pass"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./pass";' >> packages/shared/src/index.ts

# ── 2. Directory scaffolding ──
mkdir -p apps/api/src/passes/dto

# ── 3. QR service ──
cat > apps/api/src/passes/qr.service.ts <<'EOF'
import { Injectable, Logger } from "@nestjs/common";
import { readFileSync } from "fs";
import {
  createPrivateKey, createPublicKey, sign as edSign, verify as edVerify,
  type KeyObject
} from "crypto";

function canonicalize(o: any): any {
  if (Array.isArray(o)) return o.map(canonicalize);
  if (o && typeof o === "object") {
    return Object.keys(o).sort().reduce((acc, k) => {
      acc[k] = canonicalize(o[k]);
      return acc;
    }, {} as any);
  }
  return o;
}

@Injectable()
export class QrService {
  private readonly log = new Logger(QrService.name);
  private readonly privateKey: KeyObject | null = tryLoad(process.env.QR_PRIVATE_KEY_PATH, "private");
  private readonly publicKey: KeyObject | null = tryLoad(process.env.QR_PUBLIC_KEY_PATH, "public");

  sign(payload: Record<string, unknown>): string {
    if (!this.privateKey) throw new Error("QR_PRIVATE_KEY_PATH not configured");
    const data = Buffer.from(JSON.stringify(canonicalize(payload)));
    const sig = edSign(null, data, this.privateKey);
    return JSON.stringify({ payload, sig: sig.toString("base64") });
  }

  verify(signed: string): { valid: boolean; payload?: any; reason?: string } {
    if (!this.publicKey) return { valid: false, reason: "no_public_key" };
    try {
      const { payload, sig } = JSON.parse(signed);
      const data = Buffer.from(JSON.stringify(canonicalize(payload)));
      const ok = edVerify(null, data, this.publicKey, Buffer.from(sig, "base64"));
      return ok ? { valid: true, payload } : { valid: false, reason: "bad_signature" };
    } catch {
      return { valid: false, reason: "parse_error" };
    }
  }
}

function tryLoad(path: string | undefined, kind: "private" | "public"): KeyObject | null {
  if (!path) return null;
  try {
    const pem = readFileSync(path, "utf8");
    return kind === "private" ? createPrivateKey(pem) : createPublicKey(pem);
  } catch {
    return null;
  }
}
EOF

# ── 4. DTOs ──
cat > apps/api/src/passes/dto/create-pass.dto.ts <<'EOF'
import { IsIn, IsInt, IsISO8601, IsOptional, IsString, IsUUID, Length, Max, Min } from "class-validator";
export class CreatePassDto {
  @IsUUID() unitId!: string;
  @IsString() @Length(1, 120) guestName!: string;
  @IsOptional() @IsString() guestPhone?: string;
  @IsOptional() @IsString() @Length(0, 300) purpose?: string;
  @IsOptional() @IsInt() @Min(1) @Max(50) guestsCount?: number;
  @IsISO8601() validFrom!: string;
  @IsISO8601() validTo!: string;
  @IsOptional() @IsIn(["ONE_TIME", "RECURRING"]) type?: "ONE_TIME" | "RECURRING";
}
EOF

cat > apps/api/src/passes/dto/verify-pass.dto.ts <<'EOF'
import { IsOptional, IsString, Length } from "class-validator";
export class VerifyPassDto {
  @IsOptional() @IsString() qrPayload?: string;
  @IsOptional() @IsString() @Length(6, 6) code?: string;
  @IsOptional() @IsString() passId?: string;
}
EOF

# ── 5. Passes service ──
# NOTE: verify() uses `async (tx): Promise<any>` so the withTenant<T>
# callback is inferred as T = any, and the internal `return null` branch
# is legal. No `null` escapes the callback in a way tsc rejects.
cat > apps/api/src/passes/passes.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { QrService } from "./qr.service";
import { CreatePassDto } from "./dto/create-pass.dto";

const PUBLIC_APP_URL = process.env.PUBLIC_APP_URL || "https://app.oikusnexus.dev";

type PassRow = Awaited<ReturnType<typeof withTenant<unknown>>>;

@Injectable()
export class PassesService {
  constructor(private qr: QrService) {}

  private async generateUniqueCode(estateId: string): Promise<string> {
    for (let i = 0; i < 10; i++) {
      const code = String(Math.floor(100_000 + Math.random() * 900_000));
      const exists = await withTenant(estateId, (tx) =>
        tx.guestPass.findFirst({ where: { estateId, code, status: "ACTIVE", validTo: { gt: new Date() } } })
      );
      if (!exists) return code;
    }
    throw new Error("Could not generate unique pass code");
  }

  async create(estateId: string, userId: string, dto: CreatePassDto, ip: string) {
    const from = new Date(dto.validFrom);
    const to = new Date(dto.validTo);
    if (isNaN(from.getTime()) || isNaN(to.getTime())) throw new BadRequestException("Invalid dates");
    if (to <= from) throw new BadRequestException("validTo must be after validFrom");
    if (to.getTime() - from.getTime() > 1000 * 60 * 60 * 24 * 30) throw new BadRequestException("Max 30 days");

    const membership = await withTenant(estateId, async (tx) => {
      const unit = await tx.unit.findFirst({ where: { id: dto.unitId, estateId, deletedAt: null } });
      if (!unit) throw new NotFoundException("Unit not found");
      return tx.householdMember.findUnique({ where: { userId_unitId: { userId, unitId: dto.unitId } } });
    });
    const user = await withTenant(estateId, (tx) => tx.user.findUnique({ where: { id: userId } }));
    if (!user) throw new ForbiddenException();
    const isAdmin = user.role === "ESTATE_ADMIN";
    if (!isAdmin && !membership) throw new ForbiddenException("Not a member of this unit");
    if (!isAdmin && membership) {
      const perms = (membership.permissions as any) || {};
      if (perms.createPass === false) throw new ForbiddenException("No permission to create passes");
    }

    const code = await this.generateUniqueCode(estateId);

    const pass = await withTenant(estateId, (tx) =>
      tx.guestPass.create({
        data: {
          estateId, unitId: dto.unitId, createdBy: userId,
          guestName: dto.guestName, guestPhone: dto.guestPhone,
          purpose: dto.purpose, guestsCount: dto.guestsCount ?? 1,
          validFrom: from, validTo: to, type: (dto.type ?? "ONE_TIME") as any,
          code, qrPayload: "pending", status: "ACTIVE"
        }
      })
    );

    const finalQr = this.qr.sign({
      v: 1, passId: pass.id, estateId, unitId: dto.unitId, code,
      guestName: dto.guestName, validFrom: from.toISOString(), validTo: to.toISOString(),
      issuedAt: pass.createdAt.toISOString()
    });

    const updated = await withTenant(estateId, async (tx) => {
      const u = await tx.guestPass.update({ where: { id: pass.id }, data: { qrPayload: finalQr } });
      await tx.auditLog.create({
        data: {
          estateId, actorId: userId, actorRole: user.role,
          action: "PASS_CREATED", entityType: "GuestPass", entityId: pass.id,
          after: { guestName: dto.guestName, code, validFrom: from, validTo: to }, ip
        }
      });
      return u;
    });

    return this.withShareLinks(updated);
  }

  async list(estateId: string, userId: string, role: string, status?: string) {
    return withTenant(estateId, async (tx) => {
      const where: any = { estateId, deletedAt: null };
      if (role === "RESIDENT" || role === "HOUSEHOLD_MEMBER") where.createdBy = userId;
      if (status) where.status = status;
      const passes = await tx.guestPass.findMany({ where, orderBy: { createdAt: "desc" }, take: 200 });
      return passes.map((p) => this.withShareLinks(p));
    });
  }

  async get(estateId: string, userId: string, role: string, passId: string) {
    const pass = await withTenant(estateId, (tx) =>
      tx.guestPass.findFirst({ where: { id: passId, estateId, deletedAt: null } })
    );
    if (!pass) throw new NotFoundException("Pass not found");
    const ok = ["ESTATE_ADMIN", "SUPERVISOR", "GUARD"].includes(role) || pass.createdBy === userId;
    if (!ok) throw new ForbiddenException();
    return this.withShareLinks(pass);
  }

  async revoke(estateId: string, userId: string, role: string, passId: string, ip: string) {
    const pass = await withTenant(estateId, (tx) =>
      tx.guestPass.findFirst({ where: { id: passId, estateId, deletedAt: null } })
    );
    if (!pass) throw new NotFoundException("Pass not found");
    const isOwner = pass.createdBy === userId;
    const isAdmin = role === "ESTATE_ADMIN" || role === "SUPERVISOR";
    if (!isOwner && !isAdmin) throw new ForbiddenException();
    if (pass.status !== "ACTIVE") return { ok: true, status: pass.status };

    const updated = await withTenant(estateId, async (tx) => {
      const u = await tx.guestPass.update({ where: { id: passId }, data: { status: "REVOKED" } });
      await tx.auditLog.create({
        data: {
          estateId, actorId: userId, actorRole: role,
          action: "PASS_REVOKED", entityType: "GuestPass", entityId: passId, ip
        }
      });
      return u;
    });
    return { ok: true, status: updated.status };
  }

  // ── THE FIX: explicit Promise<any> on the callback ──
  async verify(estateId: string, dto: { qrPayload?: string; code?: string; passId?: string }) {
    let payload: any;
    if (dto.qrPayload) {
      const res = this.qr.verify(dto.qrPayload);
      if (!res.valid) return { valid: false, reason: res.reason ?? "bad_signature" };
      payload = res.payload;
    }
    const pass = await withTenant(estateId, async (tx): Promise<any> => {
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

  private withShareLinks(pass: any) {
    const shareUrl = `${PUBLIC_APP_URL}/p/${pass.id}?d=${encodeURIComponent(pass.qrPayload)}`;
    const whatsappText = encodeURIComponent(
      `Your guest pass for ${pass.guestName}. Valid until ${new Date(pass.validTo).toLocaleString()}. Open: ${shareUrl}`
    );
    const whatsappPhone = pass.guestPhone ? pass.guestPhone.replace(/^\+/, "") : "";
    const whatsappUrl = whatsappPhone
      ? `https://wa.me/${whatsappPhone}?text=${whatsappText}`
      : `https://wa.me/?text=${whatsappText}`;
    return { ...pass, shareUrl, whatsappUrl };
  }
}
EOF

# ── 6. Controller ──
cat > apps/api/src/passes/passes.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { PassesService } from "./passes.service";
import { CreatePassDto } from "./dto/create-pass.dto";
import { VerifyPassDto } from "./dto/verify-pass.dto";
import { Roles } from "../auth/decorators/roles.decorator";
import { CurrentUser } from "../auth/decorators/current-user.decorator";
import { requireEstate, type AuthUser } from "../auth/types";

@Controller("passes")
export class PassesController {
  constructor(private passes: PassesService) {}

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR", "GUARD") @Post()
  create(@CurrentUser() user: AuthUser, @Body() dto: CreatePassDto, @Req() req: Request) {
    return this.passes.create(requireEstate(user), user.userId, dto, req.ip ?? "");
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR", "GUARD") @Get()
  list(@CurrentUser() user: AuthUser, @Query("status") status?: string) {
    return this.passes.list(requireEstate(user), user.userId, user.role, status);
  }

  @Roles("GUARD", "SUPERVISOR", "ESTATE_ADMIN") @Post("verify")
  verify(@CurrentUser() user: AuthUser, @Body() dto: VerifyPassDto) {
    return this.passes.verify(requireEstate(user), dto);
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR", "GUARD") @Get(":id")
  get(@CurrentUser() user: AuthUser, @Param("id") id: string) {
    return this.passes.get(requireEstate(user), user.userId, user.role, id);
  }

  @Roles("RESIDENT", "HOUSEHOLD_MEMBER", "ESTATE_ADMIN", "SUPERVISOR") @Post(":id/revoke")
  revoke(@CurrentUser() user: AuthUser, @Param("id") id: string, @Req() req: Request) {
    return this.passes.revoke(requireEstate(user), user.userId, user.role, id, req.ip ?? "");
  }
}
EOF

# ── 7. Public key endpoint ──
cat > apps/api/src/passes/public-key.controller.ts <<'EOF'
import { Controller, Get } from "@nestjs/common";
import { readFileSync } from "fs";
import { Public } from "../auth/decorators/public.decorator";
@Controller("public")
export class PublicKeyController {
  @Public() @Get("qr-key")
  getQrPublicKey() {
    const path = process.env.QR_PUBLIC_KEY_PATH!;
    const pem = readFileSync(path, "utf8");
    return { publicKey: pem };
  }
}
EOF

# ── 8. Module ──
cat > apps/api/src/passes/passes.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { PassesController } from "./passes.controller";
import { PublicKeyController } from "./public-key.controller";
import { PassesService } from "./passes.service";
import { QrService } from "./qr.service";
import { PrismaService } from "../common/prisma/prisma.service";
@Module({
  controllers: [PassesController, PublicKeyController],
  providers: [PassesService, QrService, PrismaService],
  exports: [QrService, PassesService]
})
export class PassesModule {}
EOF

# ── 9. Register in AppModule ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("PassesModule")) {
  if (src.includes('import { MeModule }')) {
    src = src.replace(
      'import { MeModule } from "./me/me.module";',
      'import { MeModule } from "./me/me.module";\nimport { PassesModule } from "./passes/passes.module";'
    );
    src = src.replace("HouseholdsModule, MeModule]", "HouseholdsModule, MeModule, PassesModule]");
  } else {
    src = src.replace(
      'import { AuthModule } from "./auth/auth.module";',
      'import { AuthModule } from "./auth/auth.module";\nimport { PassesModule } from "./passes/passes.module";'
    );
    src = src.replace(
      'imports: [PassportModule.register({ defaultStrategy: "jwt" }), AuthModule]',
      'imports: [PassportModule.register({ defaultStrategy: "jwt" }), AuthModule, PassesModule]'
    );
  }
  fs.writeFileSync(p, src);
}
JS

# ── 10. Env ──
if ! grep -q "PUBLIC_APP_URL" .env.example; then
  echo "" >> .env.example
  echo "PUBLIC_APP_URL=https://app.oikusnexus.dev" >> .env.example
fi

# ── 11. Tests ──
cat > apps/api/test/m04.spec.ts <<'EOF'
import { describe, it, expect, beforeAll, afterAll } from "vitest";
import { Test } from "@nestjs/testing";
import { INestApplication, ValidationPipe } from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import { createPublicKey, verify as edVerify } from "crypto";
import { readFileSync } from "fs";
import request from "supertest";
import { AppModule } from "../src/app.module";
import { PrismaService } from "../src/common/prisma/prisma.service";

let app: INestApplication, prisma: PrismaService, jwt: JwtService;
let estateId: string, otherEstateId: string;
let adminId: string, residentId: string, otherResidentId: string;
let unitId: string, otherUnitId: string;
let adminToken: string, residentToken: string, otherResidentToken: string;

function canonicalize(o: any): any {
  if (Array.isArray(o)) return o.map(canonicalize);
  if (o && typeof o === "object")
    return Object.keys(o).sort().reduce((a, k) => { a[k] = canonicalize(o[k]); return a; }, {} as any);
  return o;
}

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api/v1");
  app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
  await app.init();
  prisma = app.get(PrismaService);
  jwt = app.get(JwtService, { strict: false });

  const now = Date.now();
  const c = await prisma.$transaction(async (tx) => {
    await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
    const a = await tx.estate.create({ data: { name: "M4", slug: `m4-${now}` } });
    const b = await tx.estate.create({ data: { name: "M4O", slug: `m4o-${now}` } });
    const uA = await tx.unit.create({ data: { estateId: a.id, block: "A", label: "1", displayName: "A1" } });
    const uB = await tx.unit.create({ data: { estateId: b.id, block: "B", label: "1", displayName: "B1" } });
    const adm = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349222000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const r = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349222000002", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    const o = await tx.user.create({ data: { estateId: b.id, phoneE164: "+2349222000003", name: "O", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: a.id, userId: r.id, unitId: uA.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    await tx.householdMember.create({ data: { estateId: b.id, userId: o.id, unitId: uB.id } });
    return { a: a.id, b: b.id, uA: uA.id, uB: uB.id, adm: adm.id, r: r.id, o: o.id };
  });
  estateId = c.a; otherEstateId = c.b; unitId = c.uA; otherUnitId = c.uB;
  adminId = c.adm; residentId = c.r; otherResidentId = c.o;

  const secret = process.env.JWT_ACCESS_SECRET!;
  const sign = (sub: string, eId: string, role: string) =>
    jwt.sign({ sub, estateId: eId, role, jti: `t-${sub}-${Date.now()}` }, { secret, expiresIn: "15m" });
  adminToken = sign(adminId, estateId, "ESTATE_ADMIN");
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

describe("M4 / Create pass", () => {
  it("creates in under 30s (A2)", async () => {
    const t0 = Date.now();
    const res = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({
        unitId, guestName: "Ada Okafor", guestPhone: "+2349222009999",
        purpose: "Family visit", guestsCount: 2,
        validFrom: new Date(Date.now() + 3600000).toISOString(),
        validTo: new Date(Date.now() + 5 * 3600000).toISOString()
      }).expect(201);
    expect(Date.now() - t0).toBeLessThan(30000);
    expect(res.body.code).toMatch(/^\d{6}$/);
    expect(res.body.whatsappUrl).toContain("wa.me");
  });
  it("QR verifies with public key", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    const pass = list.body[0];
    const pubPem = readFileSync(process.env.QR_PUBLIC_KEY_PATH!, "utf8");
    const publicKey = createPublicKey(pubPem);
    const { payload, sig } = JSON.parse(pass.qrPayload);
    const data = Buffer.from(JSON.stringify(canonicalize(payload)));
    expect(edVerify(null, data, publicKey, Buffer.from(sig, "base64"))).toBe(true);
  });
  it("rejects invalid window", async () => {
    await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "X",
              validFrom: new Date(Date.now() + 3600000).toISOString(),
              validTo: new Date().toISOString() }).expect(400);
  });
  it("rejects foreign unit", async () => {
    await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId: otherUnitId, guestName: "X",
              validFrom: new Date(Date.now() + 3600000).toISOString(),
              validTo: new Date(Date.now() + 7200000).toISOString() }).expect(404);
  });
});

describe("M4 / Cross-tenant", () => {
  it("other estate resident sees no passes", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${otherResidentToken}`).expect(200);
    expect(list.body).toHaveLength(0);
  });
  it("admin sees all", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(list.body.length).toBeGreaterThan(0);
  });
});

describe("M4 / Revocation + audit-in-tx", () => {
  it("owner revokes; idempotent; audit persisted", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes?status=ACTIVE")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    const id = list.body[0].id;
    const r1 = await request(app.getHttpServer()).post(`/api/v1/passes/${id}/revoke`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    expect(r1.body.status).toBe("REVOKED");
    const r2 = await request(app.getHttpServer()).post(`/api/v1/passes/${id}/revoke`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    expect(r2.body.status).toBe("REVOKED");

    const logs = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findMany({
        where: { estateId, action: { in: ["PASS_CREATED", "PASS_REVOKED"] } }
      });
    });
    expect(logs.some((l) => l.action === "PASS_CREATED")).toBe(true);
    expect(logs.some((l) => l.action === "PASS_REVOKED")).toBe(true);
  });

  it("audit count matches pass count (transaction worked)", async () => {
    const { passes, auditCreated } = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return {
        passes: await tx.guestPass.count({ where: { estateId } }),
        auditCreated: await tx.auditLog.count({ where: { estateId, action: "PASS_CREATED" } })
      };
    });
    expect(auditCreated).toBe(passes);
  });
});
EOF

echo ""
echo "✅ m04.sh applied. verify() returns consistent type."
