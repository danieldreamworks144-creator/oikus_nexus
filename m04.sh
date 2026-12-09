#!/usr/bin/env bash
# =============================================================
# OikusNexus — m04.sh  (Milestone 4 + hotfixes B1, B2)
# Guest passes: create, list, revoke, signed QR, share links
# Run from oikusnexus/ root:  chmod +x m04.sh && ./m04.sh
# =============================================================
set -euo pipefail

if [ ! -f "apps/api/prisma/schema.prisma" ]; then
  echo "Run this from the oikusnexus/ root." >&2; exit 1
fi

echo "→ M4: hotfixes + guest passes"

# ── HOTFIX B1 — cascades ──
cat > apps/api/prisma/schema.prisma <<'EOF'
generator client { provider = "prisma-client-js" }
datasource db { provider = "postgresql"; url = env("DATABASE_URL") }

enum Role          { RESIDENT HOUSEHOLD_MEMBER GUARD SUPERVISOR ESTATE_ADMIN SUPER_ADMIN }
enum UserStatus    { INVITED ACTIVE SUSPENDED }
enum PassType      { ONE_TIME RECURRING }
enum PassStatus    { ACTIVE REVOKED EXPIRED }
enum ApprovalStatus{ PENDING APPROVED DENIED NO_RESPONSE }
enum AlarmType     { SECURITY FIRE MEDICAL OTHER }
enum AlarmStatus   { OPEN ACKNOWLEDGED ON_THE_WAY ARRIVED RESOLVED }
enum AlarmEventType{ RECEIVED ACKNOWLEDGED ON_THE_WAY ARRIVED RESOLVED NOTE }
enum IncidentCategory { SUSPICIOUS_PERSON SUSPICIOUS_VEHICLE THEFT VANDALISM NOISE FIRE_HAZARD OTHER }
enum IncidentStatus   { NEW UNDER_REVIEW RESOLVED }
enum NoticePriority   { NORMAL IMPORTANT EMERGENCY }
enum ShiftStatus      { OPEN CLOSED }
enum ChargeStatus     { UNPAID PARTIAL PAID OVERDUE }
enum PaymentStatus    { PENDING SUCCESSFUL FAILED REFUNDED }

model Estate {
  id            String   @id @default(uuid()) @db.Uuid
  name          String
  slug          String   @unique
  logoUrl       String?
  country       String   @default("NG")
  timezone      String   @default("Africa/Lagos")
  currency      String   @default("NGN")
  language      String   @default("en")
  plan          String   @default("pilot")
  settings      Json     @default("{}")
  createdAt     DateTime @default(now())
  updatedAt     DateTime @updatedAt
  deletedAt     DateTime?
  users        User[]
  units        Unit[]
  guestPasses  GuestPass[]
  visitLogs    VisitLog[]
  alarms       Alarm[]
  incidents    Incident[]
  notices      Notice[]
  auditLogs    AuditLog[]
}

model User {
  id           String   @id @default(uuid()) @db.Uuid
  estateId     String   @db.Uuid
  phoneE164    String
  email        String?
  name         String
  photoUrl     String?
  role         Role
  status       UserStatus @default(INVITED)
  pinHash      String?
  passwordHash String?
  language     String   @default("en")
  createdAt    DateTime @default(now())
  updatedAt    DateTime @updatedAt
  deletedAt    DateTime?
  estate    Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  household HouseholdMember[]
  devices   Device[]
  contacts  EmergencyContact[]
  @@unique([estateId, phoneE164])
  @@index([estateId, role])
}

model Unit {
  id          String @id @default(uuid()) @db.Uuid
  estateId    String @db.Uuid
  block       String?
  label       String
  displayName String
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  deletedAt   DateTime?
  estate  Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  members HouseholdMember[]
  passes  GuestPass[]
  visits  VisitLog[]
  @@unique([estateId, block, label])
  @@index([estateId])
}

model HouseholdMember {
  id           String @id @default(uuid()) @db.Uuid
  estateId     String @db.Uuid
  userId       String @db.Uuid
  unitId       String @db.Uuid
  relationship String @default("owner")
  permissions  Json   @default("{\"createPass\":true,\"approveWalkin\":false,\"manageMembers\":false,\"raiseAlarm\":true}")
  createdAt    DateTime @default(now())
  updatedAt    DateTime @updatedAt
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  user   User   @relation(fields: [userId], references: [id], onDelete: Cascade)
  unit   Unit   @relation(fields: [unitId], references: [id], onDelete: Cascade)
  @@unique([userId, unitId])
  @@index([estateId, unitId])
}

model Device {
  id         String @id @default(uuid()) @db.Uuid
  estateId   String @db.Uuid
  userId     String @db.Uuid
  pushToken  String
  platform   String
  appVersion String?
  lastSeenAt DateTime @default(now())
  user User @relation(fields: [userId], references: [id], onDelete: Cascade)
  @@unique([userId, pushToken])
  @@index([estateId, userId])
}

model EmergencyContact {
  id           String @id @default(uuid()) @db.Uuid
  estateId     String @db.Uuid
  userId       String @db.Uuid
  name         String
  phoneE164    String
  relationship String?
  user User @relation(fields: [userId], references: [id], onDelete: Cascade)
  @@index([estateId, userId])
}

model GuestPass {
  id          String @id @default(uuid()) @db.Uuid
  estateId    String @db.Uuid
  unitId      String @db.Uuid
  createdBy   String @db.Uuid
  guestName   String
  guestPhone  String?
  purpose     String?
  guestsCount Int    @default(1)
  validFrom   DateTime
  validTo     DateTime
  type        PassType  @default(ONE_TIME)
  recurrence  Json?
  code        String
  qrPayload   String
  status      PassStatus @default(ACTIVE)
  createdAt   DateTime  @default(now())
  updatedAt   DateTime  @updatedAt
  deletedAt   DateTime?
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  unit   Unit   @relation(fields: [unitId], references: [id], onDelete: Cascade)
  visits VisitLog[]
  @@index([estateId, status, validTo])
  @@index([estateId, code])
}

model VisitLog {
  id           String @id @default(uuid()) @db.Uuid
  estateId     String @db.Uuid
  unitId       String @db.Uuid
  visitorName  String
  phone        String?
  photoUrl     String?
  purpose      String?
  hostUserId   String? @db.Uuid
  passId       String? @db.Uuid
  vehiclePlate String?
  checkInAt    DateTime  @default(now())
  checkOutAt   DateTime?
  loggedBy     String    @db.Uuid
  approvalStatus ApprovalStatus @default(APPROVED)
  approvalRespondedAt DateTime?
  createdAt    DateTime  @default(now())
  updatedAt    DateTime  @updatedAt
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  unit   Unit   @relation(fields: [unitId], references: [id], onDelete: Cascade)
  pass   GuestPass? @relation(fields: [passId], references: [id], onDelete: SetNull)
  @@index([estateId, checkInAt])
  @@index([estateId, checkOutAt])
  @@index([estateId, unitId])
}

model RegularVisitor {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  unitId   String @db.Uuid
  name     String
  photoUrl String?
  role     String
  schedule Json?
  createdAt DateTime @default(now())
  updatedAt DateTime @updatedAt
  @@index([estateId, unitId])
}

model Vehicle {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  unitId   String @db.Uuid
  plate    String
  owner    String?
  type     String?
  createdAt DateTime @default(now())
  @@index([estateId, plate])
}

model Blacklist {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  kind     String
  value    String
  reason   String?
  addedBy  String   @db.Uuid
  createdAt DateTime @default(now())
  @@index([estateId, kind, value])
}

model Alarm {
  id         String @id @default(uuid()) @db.Uuid
  estateId   String @db.Uuid
  unitId     String @db.Uuid
  type       AlarmType
  triggeredBy String @db.Uuid
  location   Json?
  silent     Boolean @default(false)
  status     AlarmStatus @default(OPEN)
  resolvedAt DateTime?
  createdAt  DateTime @default(now())
  updatedAt  DateTime @updatedAt
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  events AlarmEvent[]
  @@index([estateId, status, createdAt])
}

model AlarmEvent {
  id        String @id @default(uuid()) @db.Uuid
  estateId  String @db.Uuid
  alarmId   String @db.Uuid
  actorId   String? @db.Uuid
  type      AlarmEventType
  note      String?
  createdAt DateTime @default(now())
  alarm Alarm @relation(fields: [alarmId], references: [id], onDelete: Cascade)
  @@index([estateId, alarmId, createdAt])
}

model Incident {
  id          String @id @default(uuid()) @db.Uuid
  estateId    String @db.Uuid
  category    IncidentCategory
  description String
  media       Json     @default("[]")
  location    Json?
  reporterId  String?  @db.Uuid
  status      IncidentStatus @default(NEW)
  adminNotes  String?
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  @@index([estateId, status, createdAt])
}

model Notice {
  id        String @id @default(uuid()) @db.Uuid
  estateId  String @db.Uuid
  title     String
  body      String
  priority  NoticePriority @default(NORMAL)
  audience  Json     @default("{\"scope\":\"all\"}")
  sentBy    String   @db.Uuid
  sentAt    DateTime @default(now())
  estate Estate @relation(fields: [estateId], references: [id], onDelete: Cascade)
  reads  NoticeRead[]
  @@index([estateId, sentAt])
}

model NoticeRead {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  noticeId String @db.Uuid
  userId   String @db.Uuid
  readAt   DateTime @default(now())
  notice Notice @relation(fields: [noticeId], references: [id], onDelete: Cascade)
  @@unique([noticeId, userId])
  @@index([estateId, userId])
}

model Shift {
  id        String @id @default(uuid()) @db.Uuid
  estateId  String @db.Uuid
  guardId   String @db.Uuid
  post      String
  clockInAt  DateTime @default(now())
  clockOutAt DateTime?
  status    ShiftStatus @default(OPEN)
  @@index([estateId, guardId, status])
}

model PatrolCheckpoint {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  name     String
  code     String
  location Json?
  @@index([estateId])
}

model PatrolScan {
  id           String @id @default(uuid()) @db.Uuid
  estateId     String @db.Uuid
  checkpointId String @db.Uuid
  guardId      String @db.Uuid
  scannedAt    DateTime @default(now())
  @@index([estateId, guardId, scannedAt])
}

model HandoverNote {
  id       String @id @default(uuid()) @db.Uuid
  estateId String @db.Uuid
  shiftId  String @db.Uuid
  note     String
  authorId String @db.Uuid
  createdAt DateTime @default(now())
}

model Charge {
  id        String @id @default(uuid()) @db.Uuid
  estateId  String @db.Uuid
  unitId    String @db.Uuid
  label     String
  amountKobo BigInt
  currency  String @default("NGN")
  dueDate   DateTime
  status    ChargeStatus @default(UNPAID)
  createdAt DateTime @default(now())
  @@index([estateId, unitId, status])
}

model Payment {
  id         String @id @default(uuid()) @db.Uuid
  estateId   String @db.Uuid
  chargeId   String @db.Uuid
  payerId    String @db.Uuid
  provider   String
  reference  String @unique
  amountKobo BigInt
  status     PaymentStatus @default(PENDING)
  createdAt  DateTime @default(now())
  @@index([estateId, chargeId])
}

model OtpCode {
  id        String @id @default(uuid()) @db.Uuid
  phoneE164 String
  codeHash  String
  purpose   String
  attempts  Int    @default(0)
  expiresAt DateTime
  consumedAt DateTime?
  @@index([phoneE164, purpose])
}

model AuditLog {
  id          String @id @default(uuid()) @db.Uuid
  estateId    String? @db.Uuid
  actorId     String? @db.Uuid
  actorRole   String?
  action      String
  entityType  String
  entityId    String?
  before      Json?
  after       Json?
  ip          String?
  createdAt   DateTime @default(now())
  estate Estate? @relation(fields: [estateId], references: [id], onDelete: SetNull)
  @@index([estateId, createdAt])
  @@index([entityType, entityId])
}

model SyncConflict {
  id        String @id @default(uuid()) @db.Uuid
  estateId  String @db.Uuid
  entityType String
  entityId  String
  clientValue Json
  serverValue Json
  resolution String
  createdAt DateTime @default(now())
  @@index([estateId, createdAt])
}
EOF

# ── HOTFIX B2 — OTP_FIXED_CODE ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/auth/otp.service.ts";
let src = fs.readFileSync(p, "utf8");
src = src.replace(
  /const code = String\(Math\.floor\(100_000 \+ Math\.random\(\) \* 900_000\)\);/,
  'const code = process.env.OTP_FIXED_CODE ?? String(Math.floor(100_000 + Math.random() * 900_000));'
);
fs.writeFileSync(p, src);
JS

node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/auth/auth.spec.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("OTP_FIXED_CODE")) {
  src = src.replace(
    /beforeAll\(async \(\) => \{\n  const mod = await Test\.createTestingModule/,
    'beforeAll(async () => {\n  process.env.OTP_FIXED_CODE = "123456";\n  const mod = await Test.createTestingModule'
  );
  fs.writeFileSync(p, src);
}
JS

if ! grep -q "OTP_FIXED_CODE" .env.example; then
  cat >> .env.example <<'EOF'

# DEV ONLY: force all OTPs to the same code. NEVER set in production.
# OTP_FIXED_CODE=123456
EOF
fi

# ── Shared pass types ──
cat > packages/shared/src/pass.ts <<'EOF'
export interface PassPayload {
  v: 1;
  pid: string;
  eid: string;
  uid: string;
  from: string;
  to: string;
  code: string;
  n: string;
}
export interface ShareLinks {
  whatsapp: string;
  sms: string;
  url: string;
}
EOF
grep -q '"./pass"' packages/shared/src/index.ts 2>/dev/null || echo 'export * from "./pass";' >> packages/shared/src/index.ts

# ── QR service ──
mkdir -p apps/api/src/passes/dto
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
    return Object.keys(o).sort().reduce((acc, k) => { acc[k] = canonicalize(o[k]); return acc; }, {} as any);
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
    } catch (e) {
      return { valid: false, reason: "parse_error" };
    }
  }
}

function tryLoad(path: string | undefined, kind: "private" | "public"): KeyObject | null {
  if (!path) return null;
  try {
    const pem = readFileSync(path, "utf8");
    return kind === "private" ? createPrivateKey(pem) : createPublicKey(pem);
  } catch (e) {
    new Logger("QrService").warn(`Could not load ${kind} key from ${path}`);
    return null;
  }
}
EOF

# ── DTOs ──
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

# ── Passes service ──
cat > apps/api/src/passes/passes.service.ts <<'EOF'
import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from "@nestjs/common";
import { withTenant } from "../prisma/tenant";
import { AuditService } from "../common/audit/audit.service";
import { QrService } from "./qr.service";
import { CreatePassDto } from "./dto/create-pass.dto";

const PUBLIC_APP_URL = process.env.PUBLIC_APP_URL || "https://app.oikusnexus.dev";

@Injectable()
export class PassesService {
  constructor(private qr: QrService, private audit: AuditService) {}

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
    if (to.getTime() - from.getTime() > 1000 * 60 * 60 * 24 * 30) {
      throw new BadRequestException("Pass window max 30 days");
    }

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
          validFrom: from, validTo: to,
          type: (dto.type ?? "ONE_TIME") as any,
          code, qrPayload: "pending", status: "ACTIVE"
        }
      })
    );

    const finalQr = this.qr.sign({
      v: 1, passId: pass.id, estateId, unitId: dto.unitId, code,
      guestName: dto.guestName,
      validFrom: from.toISOString(), validTo: to.toISOString(),
      issuedAt: pass.createdAt.toISOString()
    });
    const updated = await withTenant(estateId, (tx) =>
      tx.guestPass.update({ where: { id: pass.id }, data: { qrPayload: finalQr } })
    );

    await this.audit.log({
      estateId, actorId: userId, actorRole: user.role,
      action: "PASS_CREATED", entityType: "GuestPass", entityId: pass.id,
      after: { guestName: dto.guestName, code, validFrom: from, validTo: to }, ip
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
    const updated = await withTenant(estateId, (tx) =>
      tx.guestPass.update({ where: { id: passId }, data: { status: "REVOKED" } })
    );
    await this.audit.log({
      estateId, actorId: userId, actorRole: role,
      action: "PASS_REVOKED", entityType: "GuestPass", entityId: passId, ip
    });
    return { ok: true, status: updated.status };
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

# ── Public key controller ──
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

# ── Controller + module ──
cat > apps/api/src/passes/passes.controller.ts <<'EOF'
import { Body, Controller, Get, Param, Post, Query, Req } from "@nestjs/common";
import type { Request } from "express";
import { PassesService } from "./passes.service";
import { CreatePassDto } from "./dto/create-pass.dto";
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

cat > apps/api/src/passes/passes.module.ts <<'EOF'
import { Module } from "@nestjs/common";
import { PassesController } from "./passes.controller";
import { PublicKeyController } from "./public-key.controller";
import { PassesService } from "./passes.service";
import { QrService } from "./qr.service";
import { PrismaService } from "../common/prisma/prisma.service";
import { AuditService } from "../common/audit/audit.service";
@Module({
  controllers: [PassesController, PublicKeyController],
  providers: [PassesService, QrService, PrismaService, AuditService],
  exports: [QrService]
})
export class PassesModule {}
EOF

# ── Register module ──
node - <<'JS'
const fs = require("fs");
const p = "apps/api/src/app.module.ts";
let src = fs.readFileSync(p, "utf8");
if (!src.includes("PassesModule")) {
  src = src.replace(
    'import { MeModule } from "./me/me.module";',
    'import { MeModule } from "./me/me.module";\nimport { PassesModule } from "./passes/passes.module";'
  );
  src = src.replace(
    "HouseholdsModule, MeModule]",
    "HouseholdsModule, MeModule, PassesModule]"
  );
  fs.writeFileSync(p, src);
}
JS

# ── env ──
if ! grep -q "PUBLIC_APP_URL" .env.example; then
  cat >> .env.example <<'EOF'

PUBLIC_APP_URL=https://app.oikusnexus.dev
EOF
fi

# ── Tests ──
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
    const b = await tx.estate.create({ data: { name: "M4 Other", slug: `m4-o-${now}` } });
    const uA = await tx.unit.create({ data: { estateId: a.id, block: "A", label: "1", displayName: "A1" } });
    const uB = await tx.unit.create({ data: { estateId: b.id, block: "B", label: "1", displayName: "B1" } });
    const adm = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349222000001", name: "Admin", role: "ESTATE_ADMIN", status: "ACTIVE" } });
    const res = await tx.user.create({ data: { estateId: a.id, phoneE164: "+2349222000002", name: "Res", role: "RESIDENT", status: "ACTIVE" } });
    const oRes = await tx.user.create({ data: { estateId: b.id, phoneE164: "+2349222000003", name: "O", role: "RESIDENT", status: "ACTIVE" } });
    await tx.householdMember.create({ data: { estateId: a.id, userId: res.id, unitId: uA.id,
      permissions: { createPass: true, approveWalkin: true, manageMembers: true, raiseAlarm: true } } });
    await tx.householdMember.create({ data: { estateId: b.id, userId: oRes.id, unitId: uB.id } });
    return { a: a.id, b: b.id, uA: uA.id, uB: uB.id, adm: adm.id, res: res.id, oRes: oRes.id };
  });
  estateId = c.a; otherEstateId = c.b; unitId = c.uA; otherUnitId = c.uB;
  adminId = c.adm; residentId = c.res; otherResidentId = c.oRes;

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
  it("creates in under 30s (acceptance A2)", async () => {
    const t0 = Date.now();
    const res = await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({
        unitId, guestName: "Ada Okafor", guestPhone: "+2349222009999",
        purpose: "Family visit", guestsCount: 2,
        validFrom: new Date(Date.now() + 3_600_000).toISOString(),
        validTo: new Date(Date.now() + 5 * 3_600_000).toISOString()
      }).expect(201);
    expect(Date.now() - t0).toBeLessThan(30_000);
    expect(res.body.code).toMatch(/^\d{6}$/);
    expect(res.body.qrPayload).toBeTruthy();
    expect(res.body.whatsappUrl).toContain("wa.me");
  });

  it("QR signature verifies with public key", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    const pass = list.body[0];
    const pubPem = readFileSync(process.env.QR_PUBLIC_KEY_PATH!, "utf8");
    const publicKey = createPublicKey(pubPem);
    const { payload, sig } = JSON.parse(pass.qrPayload);
    const data = Buffer.from(JSON.stringify(canonicalize(payload)));
    expect(edVerify(null, data, publicKey, Buffer.from(sig, "base64"))).toBe(true);
    expect(payload.passId).toBe(pass.id);
  });

  it("rejects invalid window", async () => {
    await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId, guestName: "X",
              validFrom: new Date(Date.now() + 3_600_000).toISOString(),
              validTo: new Date(Date.now()).toISOString() }).expect(400);
  });

  it("rejects unit you don't belong to", async () => {
    await request(app.getHttpServer()).post("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`)
      .send({ unitId: otherUnitId, guestName: "X",
              validFrom: new Date(Date.now() + 3_600_000).toISOString(),
              validTo: new Date(Date.now() + 7_200_000).toISOString() }).expect(404);
  });
});

describe("M4 / Cross-tenant", () => {
  it("other estate resident sees no passes", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${otherResidentToken}`).expect(200);
    expect(list.body).toHaveLength(0);
  });
  it("other resident cannot revoke", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    await request(app.getHttpServer()).post(`/api/v1/passes/${list.body[0].id}/revoke`)
      .set("Authorization", `Bearer ${otherResidentToken}`).expect(404);
  });
  it("admin sees all passes", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes")
      .set("Authorization", `Bearer ${adminToken}`).expect(200);
    expect(list.body.length).toBeGreaterThan(0);
  });
});

describe("M4 / Revocation", () => {
  it("owner revokes; idempotent", async () => {
    const list = await request(app.getHttpServer()).get("/api/v1/passes?status=ACTIVE")
      .set("Authorization", `Bearer ${residentToken}`).expect(200);
    const id = list.body[0].id;
    const r1 = await request(app.getHttpServer()).post(`/api/v1/passes/${id}/revoke`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    expect(r1.body.status).toBe("REVOKED");
    const r2 = await request(app.getHttpServer()).post(`/api/v1/passes/${id}/revoke`)
      .set("Authorization", `Bearer ${residentToken}`).expect(201);
    expect(r2.body.status).toBe("REVOKED");
  });
});

describe("M4 / Audit", () => {
  it("PASS_CREATED and PASS_REVOKED logged", async () => {
    const logs = await prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;
      return tx.auditLog.findMany({ where: { estateId, action: { in: ["PASS_CREATED", "PASS_REVOKED"] } } });
    });
    expect(logs.some((l) => l.action === "PASS_CREATED")).toBe(true);
    expect(logs.some((l) => l.action === "PASS_REVOKED")).toBe(true);
  });
});
EOF

echo ""
echo "✅ m04.sh applied."
echo ""
echo "Run:"
echo "  pnpm install"
echo "  pnpm --filter @oikusnexus/api exec prisma migrate dev --name add_cascade_deletes"
echo "  pnpm --filter @oikusnexus/api exec prisma generate"
echo "  test -f apps/api/secrets/qr-private.pem || pnpm --filter @oikusnexus/api keys:gen"
echo "  pnpm --filter @oikusnexus/api test"
