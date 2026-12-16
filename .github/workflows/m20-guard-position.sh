#!/usr/bin/env bash
# Guard location check-ins. Apply after other enabled overlays.
set -euo pipefail
target=${1:-.}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
base64 --decode <<'NEXUS_GUARD_POSITION_ARCHIVE' | tar -xzf - -C "$scratch"
H4sIAAAAAAAAA+07XXPbOJJ59q9AmK01eaYoyZ+JJCpxHM2Mp+IkZzmzV+VxZSgSkjCmSC5B2tYp
vLpfc+/7dO/zU+6XXDcAkqDixJOty9xtnVCVBCKARn+ju4F4SRIuHT5/9A1bB9rh/j78e9DtdLva
v6Id7nYOH3UP9jpHR3vdvYO9R53u3lH38BHpfEukypbzzEsJeeTHAb1reTMaZffOe2j8H7Q9edzO
edqesKhNoxsy8fh8i9OMtGgek4QldOqxcGv89v35yejDq9Nz909mwNLIW1Bi/MlMqRcmXjaHfsew
DItcHJ9/P7qQE1fdXsspSASMI4PB9o/j7S0/jnhGptxN6V9zllLTmHLDshFE/Ql/GVZ/K0ljn3Lu
+HPY0Sx/AZZOvQtMm+aRn7E4In6cLE3EzA4oz6zVFJbCp+9YSMfLyDcRrvNrzKIGrJo0G9daYvGO
0TZ2xM9+UW8AAPy5OQV4tmdPrNUWkfRwF7YCVgTVVmKOkWfTp0gIYVOTOyzywxyAmxPLSmmWp1E5
wpOQZaZnOSGNZtn8sevuWtk8jW/JKE3j1DRGdwn1MxqQs+5Bjxg7CH7HgI6H0GHz25RltLk7YpSE
nk9NzzYtdwi79rcKJQEvYa7hJQlvQ6/NU78N2LEAdLu18BLDXsSBCyPABv27A5/zkDoZN/pbgtvG
LPfSoJXEnCGHgN9RlsZhSFOcZAMIlKNgG6y1jRdnAoK5IvVM3iOXp2qXMy85qQaubAKCuoGB9Tlj
mt4wn16RwjLsrW22SOI0IyvyPWLzTiFTAyIFmabxghhO+7P4Gv2fowrOOQ0YV5vUi522Hy8WcdRO
cVj+7XA5C5d/FXH255B9kGq7gR7yYNvqK7kK8pRkF/EE9KAlPhn2PF5QV/RBqChw7qeURrz9AwyM
RR9EdgeCBZUEjaJ3jGdcqBMutaS2o8gbeIs19j1whd5LyeN628iWCSVyI+IaNiml1gBXyanxFZnb
WL69BnybiDb4idFbwrNlSN0Vd+Y0jYvhdjXa3Kk9/Dn60jLcQrkrYGPFusTzr+EQcH7lgJedXM/c
H8dv3ziJl3Jq3ucGLIHr9cwJaEIjEKXPKL806F0St8LY9wSBV67xb90jp+N0jc8atNiHZymLZmy6
NAGkHeVhaO9aO8bPkaFbd7BgUWnf2AcrT9YsPAEiXDEoiJrRz0kfxzTp55yWLOTSxhFGLQ+cbpey
HcOGEzhdUarbdm2nOhCbCNFWcqltVZ+lmWcD6PrGla8Ge0GxgjGCE4xsAt4UtuI0FI7UJnE0Fn1S
9Iic0yPv4O/+NqjmV0MBmy0xVQDLn72KssurfmOfddRJ1VYLL70G83dAUua2/Ys2UsEVY4k7BMFo
DaSXOGE0G9zCIfbxo+gPqaf6XjbgcZ7N1Y9hBOycq7OIoC71G8CkMl3e2csrF1zSr0CneSlA2mL9
ldWcrwANZuSaLt1V4rCgAEawKKPp6AY0j7tGFEfUGDaWgQGmKIg7d3XXOiwILF3iv7csgKhg1d0t
yJyy2TyTfbCFEIF7NxCYeJOQPjeedDpHzw6fGT3jyeH+0f7TiVGAOafxNXWN2zkYkqF+/kWC3C3a
n6CQ0TuJws4zhcJT2Au88pj9K4Dp7hpyZ+NJt7t3uD8xhoADRgjFoI1rmwAH7dlQZ05hFdqvhnx/
+VQPJONTEBWcXS5ay7nom1Z/+4Fx9GlyuFYVGyLcLOe2D+7munB1s0KI6/uvUEnJn/9MBkr7hThB
DQecqkAr9Dh/A7S7xiRO4aBCXMC1BSRp7RMOLpK2lq3dhpwH8119HXK2NYnDwBgKt0z8OfWvWwzs
x9SUXAZEhTVoz3cb0JLhSlIF7E/0kU8tZBCwG00j1wSFigE2UgtTfSC//Sdpatlx2QU9e5nzJSgZ
zjnDqHLh3ZkdW3SnYQwhmymY3Uoc30vAKmhwnFntLiQ7llVw4s1iXPvb3+Rqn7IQ7Nbz/Tz1/KVV
kEUDyZX5WMjk40cirRt/ORPkOb/sXFXfh/r33fI7WL3+vVt/b8zfu7JQ6AYi9ibOwFXFGfg4Q1fc
QRt4OdR0GdgldaLm6qfqU0nErYVTCIn8Ig6tH8db/9tZ0P/f9qUA/n9qj4fy/73dTp3/dw4h/z86
2t3k/39Iq2Kyl15wDhk4xA2jO58mqA02eRkHS5voWcsriHcyyEG+i9MJCyCe1GZ/TyEQ+gECYJwI
Z0xWBXMvIoD7K1cJFIaZ5bYneZoCS99zPU1z2h6EKe2A+nHqZXEKC+W0FhxeqVN91wGdxyHlXwKR
4oT716rSwwiPFKoC0mNYfi9WOMobO/8d2WK9+pZl8wsaeVGmr01SxhceRBY4ANNVZA9OEw58kwpE
e0RmAzZhQdm3iDska1l576bbM8gOkaugY4ifLCizxiwLAeqeMMb+FmYmgFkVA994IQs8zEbuTBYl
edYjeXQdxbcgcfi7B5HjYkJTi2AoqmIPAqeLTTBSJOWpZpP6KISv5WEKRANBAi55/pysCot4HFgK
UgoGJX1qPxFSyR0EUrgy0rCBRKTEBn54dxVq0CGMq1/AIXFYoRzjKYy4rksMOWbgwfVGdB3Gv2MR
BI9mJA7GiAxd3EH2By5ugPiwKTEfC3RMJLr1rGM/61h4xpZfgYJW92nHhj/694oxHfsAAwMYUoeo
mqDxC+hrHaJ4sLdTTi9JqJn5GEmZxKDpHmSEkkxRSIrgHL7Hwk0DVJx4oHeUz0lAhQqXWalQzUp+
jsjoyyD/KyRsE9AosC5+DJojoyUWmUCHrcVGO6iDBUYDWy9qd7NeXwKSlHaKUPKz9Z5KE9PcB1M3
wZpuUPWFEfYaBgtqC3sSUk7xOCS9BA09TiHyN/Ne5Qkw/QvB6ozv3x+fvzLIR2KMxhfHF6MPx6/O
Tt8YyAlhb5UtyuRMaqy0vlNU2oa7MXOVRqEi5Q5uIcSIHUuT3qcO11QLlUhqR2KWe9mKnOwO3UKZ
KqoiAXIGkPFuPQYu4M4RrnXKouA7lvIMUt7bOU0pJrM1OHQ0uZiJvxBFyIZFHA5sOT65OP1pZNhV
KBiIsyJAuYtKBSn91mp9CLxAUebVOIz7gPDQOxRVliksTaD9+/hCatq8PGDZ63jm+ClFnq/AoXm9
lcYnBHsa9GrixBc8VHqSTClboCHKWLa8AMvrGVKChi2/wfISYFFjrRXmOJFilR6noTvk+T2COPOi
pVkn+FIeNdJCG5UyqhyvVwmhZjDyt7AVb1fAWWSsqHWLXhnMg+PtkcurEu3KzmseKRoKOUVSKGzn
BZ71pkVeiDPYVCih+5Hqx+deSs0X2lEPkxuG9QIDDfg4gX8qh960nykDJW4cRhMRnLyCXw5MNy3F
cnUEVaKodXwOJ7Bm2XbJO+Pd2/HpxenbNx/GPxyfjz6cj/75PUhn9MpQILX15TmemXAW14ZW6o21
XqYDtC3Y4F+OLwwb+k7lC5vGu6p9ZGNWUTNZRl5fYnMWJ1/gcpOdfyd/Lt6++x3sAeX7DHvWqEaU
EypVUiMVAkmNzoahwGcZYZrGiefPaUu5fcAyilsAL6UaS0IGivnVLJH1bP4lzjQdv2TUh5JN4w/H
Jyej8bjmUFmxueUVzHcQ6jFOHS8MTbmfKFhIvMWHT3126t02cZLsnq1ro1jusIrdynfCcovcU+7T
DUyrZovpIhjDFejxBirg0KxwuOYwGtpLhpp5gotbOY4jcLOhAzML0tMQKda1Q4SXNQBZfu3hX7A4
xILXSxnqWEQpT7GpJHxl++Q25xvs8UD+v9/tHK3l/wcHh51N/v9HNP1OZizywzILhUjJz/RM9WWe
ZRgBXdA7iO9Faa8xtxVB2nCjJbf/hN7jdZlNyJnNey8NupewRqqdMEx7Vbgf0KmXh1pS2lBbU889
Lyc5h7AAy69XsjguyDKnXsipVWeQl1GMuT6fx7eNeYb02dIPV/vlCfo7sy4H98ik9D3SR+OGJp5j
yokh4BIYZGHpsvLl6IvrlA1jQSyeQ8BHA4vU4Z5088AH01i7tjbs1YLCYRT0jFej16OLkVFoVzFy
4+o+LaWL+IYGkrMn8WLhRYFjaPOrtwgyDNQPDFPiUIrQSWX6CCE3nYmS/zuawiHGsaJ7jAyDIMyZ
pZCCNElRKFWTQZ4Ro4FD3sQihq8yTg7Whch9Bil1TvtxDMelnbEFnniLpD6oK0zhSFSnfskIid+q
TFZ71dTjMsH9gc3mzWxDblQV5oWs8LwC2hRNQEA1CsiwBZ5W5AKk7c08Fum0rFNRx3gV+iDsgRYJ
yppEMbxHAUilARB0QGgpAue10LPmP+TqPUULdFmWB9SG1L36FsMC8bHizhrlWqreq9huV0pcpRA1
+yR7XntAaXm1Ayki2dFV/zkxqh8GhAIGmi5EeDvyFuK3v+H8+oZkDSeYVxFokAWuUKwjXia2QtXC
8MGsg24ni1HwIb0AKsaCVVXiUBAfr8Eq2b4XNg/GCQKbsnSBCntMkpTesDjnFVlk4S3RykDc5IZx
hpTlkBCGBCSqdhZ6IOUPdg4h3xIrKOgxlFsSg0VdX2m8SVhNPP9aGtxJHMZpT91q2okXBEBBr7tv
y4u4cy9gkAV2d+2Zl/Se2gsvnbHoJ5pmDIjudTuFuv8aoBOv4ONt3F/EHWvPOOp0DNuX2zzp7u36
+x0DVr0Fo82zJXK58uglBwbti+oGtAm4hLN7uDfZf4ZwxpgLkjii1bWQLDMt4zwtK5TiSQEn0zgF
v0uymBxg4S3PgI/oMWpugFuFPnDAaaAgDyoCig5IGHJHOIk0XYOoGTuBu0KVKwCfdyAl7q5MUUC9
iVlQunzh0gvS/jJsoblfA1bK/XNwz4XTJotlxaWvAl7DXT1+jOecuI/7smTQjwE4NmEhy5av4SA/
pzPY2DWSOERtG64QUqE4jbo6aKOWDvubsPsft6295/kmezwQ/+8e7e+tvf89gM4m/v8jmh7/j6ZT
8Zbp4VRAD9ZftEM2UfG6CtebL7pcglVHGZf0Rd1R9TEskTFOH6MR1a1ikPJ36bZ7KuLur0dIfS06
UTHTp9dYzWcvesIgHnVxmulpwKB+tTU0L6/0vEG9pkFn2EwcXscensaqeFM9aPmvf/8PQ18vXoZA
8LqWn6zVMStxmNK9qySDisI9OGdXVHFJmkcR7OmK40RV45qZSwhYmVYj+VCL8AYpiP18gUH3XNTQ
rbXAuwSPmzWrRRipuzXO5aCe55RTsdbuagGuqOJor+KwyvOFUHflY52vV5f39GSnvBMAjvwOciAs
pZmJ+DiiioQFt9QdmliXSu1ardK6hNUSs/HWDSnW4+BUe9vTnFVYloYiKoqKhFOKOonvpKrXghBP
CU3hhN5QYN5eB3AEvgW8ztHqwJRNTUmstUJKUDElePmIqgabR5XZYOxZVMlHFX42NUcOF1qxUoSy
IhZw8fl4tR8qbkNZAafH63wXwYjUvL66L6imQMwqXgO+ZjyjERZy6638uRfNILCtvygm6AA1JDEX
SV1A7RQfGd54oYlzbHGVbamLx2VjHGlZJ8EWD7MatUdBsrI0ySEfXE9agREbW2sf5XZWvyJV5t5f
Ra0sZNrK5ZSV0Po5qV79BNXVNHUoHIvVfO33YGx2Pjp+dTZyFsE3PGMeOP+7ev1vf/8I///Pweb8
/2PaMf7/L3K22yHeFJ+TnnWfkQmF1IsSOLsy8BV4Uuhv1x3yiiZhvMSL3xkOHr87JR4kY6q4JPop
neQsDGSdziHn8saby6t3cujs7si0Dy/GCM8T9IsOuYAEEPIaQEgMoo3j1SrskdH6ElXsUV7GBI2k
EYxMvvZxyFvAmJT/ewJy9ETkk9Wp3CceAYfLpqwGIV4u4jsRSvExK84vX+qSk+p9qshfkwz6NuGA
G6T706ogRvD9P3yEFRdzioUXKvy+jAzK+gRSx/CuBHO8MrMVOZ8XwhmZgFPhBLNBABFh1pZS+ULD
jOJ0Ifx3fU5YIikGhsQLSMt9zBPFc14C6N+XKpOf1O0NohWqRx8cH28Ac5TLFDxWXGE8DmW+DyiX
Mlcqgu8t4jxzNvnfpm3apm3apm3apm3apm3apm3apm3apm3apm3apm3apm3a/6X23wisYUsAUAAA
NEXUS_GUARD_POSITION_ARCHIVE
bash "$scratch/apply.sh" "$target"
mkdir -p "$target/docs/guard-position"
cp -R "$scratch/README.md" "$target/docs/guard-position/"
printf '%s\n' 'Guard positioning applied. See docs/guard-position/README.md for staging.'

# M22: Guard PIN setup and sign-in
node - "$target" <<'PIN22'
const fs=require('fs'),crypto=require('crypto'),root=process.argv[2]+'/apps/';
const patch={
  "api/src/auth/auth.service.ts": [
    "f9f098eaf9c3aac675b7bc25407816c8bf4ea89f1f9c3af5a89746e886655d59",
    [
      [
        0,
        0,
        "import { withTenant } from \"../prisma/tenant\";\nimport { randomInt } from \"node:crypto\";\nimport type { AuthUser } from \"./types\";\n"
      ],
      [
        66,
        0,
        "  private async guardLimit(phone: string, ip: string, scope: string) {\n    const key = scope + \":\" + createHash(\"sha256\").update(phone).digest(\"hex\");\n    if (await this.redis.countWithinWindow(scope+\":ip:\"+createHash(\"sha256\").update(ip).digest(\"hex\"),900)>120 ||\n        await this.redis.countWithinWindow(key,900)>5)\n      throw new HttpException(\"Too many attempts. Wait 15 minutes.\",429);\n    return key;\n  }\n  async inviteGuard(actor: AuthUser & {impersonatedBy?:string|null}, phone: string, ip: string) {\n    if (!actor.estateId || actor.role!==\"ESTATE_ADMIN\" || actor.impersonatedBy) throw new ForbiddenException();\n    const estateId=actor.estateId;\n    await this.guardLimit(phone,ip,\"guardInvite\");\n    const code=String(randomInt(1000000000,10000000000));\n    const marker=\"setup:\"+ (Date.now()+600000) +\":\"+await bcrypt.hash(code,10);\n    const name=await withTenant(estateId,async tx=>{\n      const admin=await tx.user.findFirst({where:{id:actor.userId,estateId,role:\"ESTATE_ADMIN\",status:\"ACTIVE\",deletedAt:null}});\n      if(!admin) throw new ForbiddenException();\n      const where={estateId,phoneE164:phone,role:\"GUARD\" as const,status:\"ACTIVE\" as const,deletedAt:null};\n      const u=await tx.user.findFirst({where});\n      if(!u || (u.pinHash && !u.pinHash.startsWith(\"setup:\"))) throw new NotFoundException(\"No active guard awaiting first PIN at this number.\");\n      const result=await tx.user.updateMany({where:{...where,id:u.id,pinHash:u.pinHash},data:{pinHash:marker}});\n      if(result.count!==1) throw new ForbiddenException();\n      await tx.auditLog.create({data:{estateId,actorId:actor.userId,actorRole:actor.role,action:\"GUARD_SETUP_ISSUED\",entityType:\"User\",entityId:u.id,ip}});\n      return u.name;\n    });\n    return {code,name};\n  }\n  private async activeGuard(phone:string) {\n    return this.prisma.$transaction(async tx=>{\n      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;\n      const rows=await tx.user.findMany({where:{phoneE164:phone,deletedAt:null,status:\"ACTIVE\",role:{in:[\"GUARD\",\"SUPERVISOR\"]}},take:2});\n      return rows.length===1 ? rows[0] : undefined;\n    });\n  }\n  async activateGuard(phone:string,code:string,pin:string,ip:string){\n    await this.guardLimit(phone,ip,\"guardActivate\");\n    const u=await this.activeGuard(phone);\n    const fail=new UnauthorizedException(\"Check the phone and setup code, or request a new code.\");\n    if(!u?.estateId || u.role!==\"GUARD\" || !u.pinHash?.startsWith(\"setup:\"))throw fail;\n    const [,expiry,hash]=u.pinHash.split(\":\");\n    if(!(Number(expiry)>Date.now()) || !await bcrypt.compare(code,hash))throw fail;\n    const pinHash=await bcrypt.hash(pin,12),estateId=u.estateId;\n    await withTenant(estateId,async tx=>{\n      if(Number(expiry)<=Date.now())throw fail;\n      const result=await tx.user.updateMany({where:{id:u.id,estateId,phoneE164:phone,role:\"GUARD\",deletedAt:null,status:\"ACTIVE\",pinHash:u.pinHash},data:{pinHash}});\n      if(result.count!==1)throw fail;\n      await tx.auditLog.create({data:{estateId,actorId:u.id,actorRole:u.role,action:\"GUARD_PIN_SET\",entityType:\"User\",entityId:u.id,ip}});\n    });\n    return {ok:true};\n  }\n"
      ],
      [
        67,
        8,
        "    const key=await this.guardLimit(phone,ip,\"guardSignIn\");\n    const user=await this.activeGuard(phone);\n    if(!user?.estateId || !user.pinHash || user.pinHash.startsWith(\"setup:\") || !await bcrypt.compare(pin,user.pinHash))\n      throw new UnauthorizedException(\"Invalid phone or PIN.\");\n    await this.redis.del(key);\n"
      ]
    ]
  ],
  "api/src/auth/auth.controller.ts": [
    "528cea34aedcf0fa2c8f1de63e252bf9b474d1b03d4fd7d2924dcb31a4b22c05",
    [
      [
        0,
        0,
        "import { Header } from \"@nestjs/common\";\nimport { ActivateGuardDto } from \"./dto/guard-pin.dto\";\n"
      ],
      [
        35,
        0,
        "\n  @Roles(\"ESTATE_ADMIN\") @Post(\"guard/pin/invite\") @HttpCode(200) @Header(\"Cache-Control\",\"no-store\")\n  invite(@CurrentUser() actor: AuthUser,@Body() dto:OtpRequestDto,@Req() req:Request){\n    return this.auth.inviteGuard(actor,dto.phone,req.ip??\"\");\n  }\n  @Public() @Post(\"guard/pin/activate\") @HttpCode(200)\n  activate(@Body() dto:ActivateGuardDto,@Req() req:Request){\n    return this.auth.activateGuard(dto.phone,dto.code,dto.pin,req.ip??\"\");\n  }\n"
      ]
    ]
  ],
  "api/src/auth/dto/guard-pin.dto.ts": [
    "9f2bc00b79e2575efce1e990afebaa13397fe7b2451722e0c4b1dd0447e97808",
    [
      [
        6,
        0,
        "\nexport class ActivateGuardDto {\n @IsString() @Matches(/^\\+[1-9]\\d{7,14}$/) phone!:string;\n @IsString() @Matches(/^\\d{10}$/) code!:string;\n @IsString() @Matches(/^\\d{6}$/) pin!:string;\n}\n"
      ]
    ]
  ],
  "admin/app/onboarding/page.tsx": [
    "eedf828321b255abefa4267f01019f674389041c80dc7b35d0126dc13e9c2f89",
    [
      [
        134,
        1,
        "          <p className=\"text-sm text-gray-600 mb-3\">Add a guard once, then use step 3 for first sign-in.</p>\n"
      ],
      [
        155,
        0,
        "        <GuardSetup />\n"
      ],
      [
        159,
        0,
        "\nfunction GuardSetup(){\n const [phone,setPhone]=useState(\"\"),[busy,wait]=useState(false),[error,show]=useState(\"\");\n const [invite,set]=useState<{name:string;code:string}>();\n useEffect(()=>{\n   if(!invite)return;\n   const timer=setTimeout(()=>set(undefined),600000);\n   return ()=>clearTimeout(timer);\n },[invite]);\n return <section className=\"bg-white border rounded-lg p-6 space-y-3\">\n <h2 className=\"text-xl font-semibold text-navy\">3. Set up Guard PIN</h2>\n <p>For an existing guard without a PIN. Verify their identity in person before sharing the setup code. A new code replaces the previous one.</p>\n <form className=\"flex flex-wrap gap-2\" onSubmit={async e=>{\n   e.preventDefault();if(busy)return;\n   wait(true);show(\"\");set(undefined);\n   try{set(await api<{name:string;code:string}>(\"/auth/guard/pin/invite\",{method:\"POST\",body:JSON.stringify({phone:phone.replace(/[\\s()-]/g,\"\")})}))}\n   catch(err){show(errorMessage(err))}finally{wait(false)}\n }}>\n <input className=\"border rounded p-2\" aria-label=\"Registered guard phone\" placeholder=\"+234...\" type=\"tel\" required disabled={busy} value={phone} onChange={e=>{setPhone(e.target.value);set(undefined)}}/>\n <button disabled={busy} className=\"bg-amber rounded p-2\">{busy?\"Creating\u2026\":\"Create setup code\"}</button></form>\n {error&&<p role=\"alert\">{error}</p>}\n {invite&&<div className=\"bg-slate-100 p-4 rounded\"><p>{invite.name} \u00b7 {phone}</p>\n <strong className=\"text-2xl tracking-widest\">{invite.code}</strong>\n <p>Valid once for 10 minutes. In Guard, tap First time? Set my PIN.</p>\n <button className=\"underline\" onClick={()=>set(undefined)}>Hide code</button></div>}\n </section>\n}\n"
      ]
    ]
  ],
  "mobile-guard/src/screens/LoginScreen.tsx": [
    "5a3a016e5c95be09fadd4627af4d152c71027d693e96a844f48eb18adc170be9",
    [
      [
        1,
        1,
        "import { ScrollView, View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from \"react-native\";\n"
      ],
      [
        11,
        0,
        "  const [mode,change]=useState<\"login\"|\"setup\"|\"sms\">(\"login\");\n  const [pin,setPin]=useState(\"\"),[confirm,repeat]=useState(\"\");\n  function switchMode(next:typeof mode){\n    setPin(\"\");repeat(\"\");setCode(\"\");setStage(\"phone\");change(next);\n  }\n  async function submit(){\n    if(loading)return;\n    if(!/^\\+[1-9]\\d{7,14}$/.test(phone))return Alert.alert(\"Use the registered number starting with +234, without the first 0.\");\n    if(mode===\"setup\" && (!/^\\d{10}$/.test(code)||!/^\\d{6}$/.test(pin)||confirm!==pin))\n      return Alert.alert(\"Enter the 10-digit setup code and the same six-digit PIN twice.\");\n    if(mode===\"login\"&&!/^\\d{4,6}$/.test(pin))return Alert.alert(\"Enter your PIN.\");\n    setLoading(true);\n    try{\n      if(mode===\"setup\"){\n        await api(\"/auth/guard/pin/activate\",{method:\"POST\",body:JSON.stringify({phone,code,pin})});\n        switchMode(\"login\");Alert.alert(\"PIN saved\",\"Sign in with your new PIN.\");return;\n      }\n      const res=await api<{accessToken:string;refreshToken:string}>(\"/auth/guard/pin/verify\",{method:\"POST\",body:JSON.stringify({phone,pin})});\n      await setTokens(res.accessToken,res.refreshToken);\n      setPin(\"\");registerForPush().catch(()=>{});onLoggedIn();\n    }catch(e){Alert.alert(\"Guard access\",(e as Error).message)}\n    finally{setLoading(false)}\n  }\n"
      ],
      [
        33,
        1,
        "    <ScrollView keyboardShouldPersistTaps=\"handled\" style={{backgroundColor:\"#0F2A44\"}} contentContainerStyle={[s.c,{flex:0,flexGrow:1}]}>\n"
      ],
      [
        35,
        1,
        "      {mode!==\"sms\"?<>\n      <Text style={{color:\"white\",marginBottom:12}}>{mode===\"setup\"?\"Get a setup code from your estate admin. Choose a private PIN.\":\"Sign in with your registered number and PIN.\"}</Text>\n      <TextInput style={s.i} placeholder=\"+234...\" placeholderTextColor=\"#666\" keyboardType=\"phone-pad\" value={phone} onChangeText={v=>setPhone(v.replace(/[\\s()-]/g,\"\"))}/>\n      {mode===\"setup\"&&<TextInput style={s.i} placeholder=\"10-digit setup code\" placeholderTextColor=\"#666\" secureTextEntry keyboardType=\"number-pad\" maxLength={10} value={code} onChangeText={setCode}/>}\n      <TextInput style={s.i} placeholder={mode===\"setup\"?\"New 6-digit PIN\":\"PIN\"} placeholderTextColor=\"#666\" secureTextEntry keyboardType=\"number-pad\" maxLength={6} value={pin} onChangeText={setPin}/>\n      {mode===\"setup\"&&<TextInput style={s.i} placeholder=\"Confirm PIN\" placeholderTextColor=\"#666\" secureTextEntry keyboardType=\"number-pad\" maxLength={6} value={confirm} onChangeText={repeat}/>}\n      <TouchableOpacity style={s.b} disabled={loading} onPress={submit}><Text style={s.bt}>{loading?\"\u2026\":mode===\"setup\"?\"Save PIN\":\"Sign in\"}</Text></TouchableOpacity>\n      </>:stage === \"phone\" ? (\n"
      ],
      [
        52,
        1,
        "    <TouchableOpacity disabled={loading} onPress={()=>switchMode(mode===\"login\"?\"setup\":\"login\")}><Text style={{color:\"white\",paddingVertical:18}}>{mode===\"login\"?\"First time? Set my PIN\":\"Back to PIN sign-in\"}</Text></TouchableOpacity>\n    {mode===\"login\"&&<TouchableOpacity disabled={loading} onPress={()=>switchMode(\"sms\")}><Text style={{color:\"white\"}}>Use SMS if enabled</Text></TouchableOpacity>}\n    </ScrollView>\n"
      ]
    ]
  ]
};
for (const [file,[expected,changes]] of Object.entries(patch)){
 const path=root+file;
 if(file.startsWith('mobile-guard/')&&!fs.existsSync(path))continue;
 const old=fs.readFileSync(path,'utf8');
 if(crypto.createHash('sha256').update(old).digest('hex')!==expected)throw Error('Unexpected base version: '+file);
 const lines=old.match(/[^\n]*\n|[^\n]+$/g);
 for(const [start,n,value] of changes.reverse())lines.splice(start,n,value);
 fs.writeFileSync(path,lines.join(''));
}
console.log('M22 Guard PIN installed');
PIN22

# M57: Nexus dashboards and resident services setup and sign-in
node - "$target" <<'RES57'
const fs=require('fs'),crypto=require('crypto'),root=process.argv[2]+'/apps/';
const patch={
  "mobile-guard/src/screens/VisitorListScreen.tsx": [
    "435b73603723daee9d7cb807cdc95b3c21b72eb8f9bffbc845c67807ce10df09",
    [
      [
        15,
        1,
        "  useEffect(() => { load(); const timer=setInterval(load,60000);return ()=>clearInterval(timer); }, []);\n"
      ],
      [
        36,
        0,
        "              {item.pass?.validTo&&Date.parse(item.pass.validTo)<Date.now()&&<Text style={{color:\"#b45309\",fontWeight:\"700\"}}>Pass expired \u00b7 confirm departure with host</Text>}\n"
      ],
      [
        38,
        1,
        "            <TouchableOpacity style={s.checkoutBtn} onPress={() => Alert.alert(\"Confirm departure\",item.visitorName,[{text:\"Cancel\"},{text:\"Check out\",onPress:()=>checkout(item.id)}])}>\n"
      ]
    ]
  ],
  "mobile-guard/src/screens/HomeScreen.tsx": [
    "5af87c9d7c378fab75d8857dde85c106d938d2b342caacc97ba044bca4dae68c",
    [
      [
        0,
        2,
        "import { useState, useEffect, useRef } from \"react\";\nimport { api } from \"../api\";\nimport { AppState, Linking, Alert, TextInput, View, Text, TouchableOpacity, StyleSheet, ScrollView } from \"react-native\";\n"
      ],
      [
        4,
        0,
        "import {CameraView,useCameraPermissions} from \"expo-camera\";\n"
      ],
      [
        13,
        0,
        "  | { kind: \"desk\" }\n  | { kind: \"register\" }\n  | { kind: \"parcels\" }\n"
      ],
      [
        21,
        1,
        "\n"
      ],
      [
        25,
        1,
        "  { kind: \"visitors\", title: \"Inside now\", detail: \"View guests and record departures\", marker: \"03\" },\n  { kind:\"register\",title:\"Gate register\",detail:\"Staff, cars, handover and patrols\",marker:\"04\" },\n  { kind:\"parcels\",title:\"Parcel desk\",detail:\"Log deliveries and record collection\",marker:\"05\" },\n  {kind:\"desk\",title:\"Moving clearance\",detail:\"Today\u2019s approved moves\",marker:\"06\"},\n"
      ],
      [
        48,
        0,
        "  if(screen.kind===\"desk\")return <EstateDesk back={()=>setScreen({kind:\"home\"})} resident={false}/>;\n  if(screen.kind===\"register\")return <GateRegister back={()=>setScreen({kind:\"home\"})}/>;\n  if(screen.kind===\"parcels\")return <Parcels back={()=>setScreen({kind:\"home\"})}/>;\n"
      ],
      [
        66,
        15,
        "\n      <View style={{backgroundColor:\"#422A27\",borderRadius:14,padding:16,marginBottom:12}}>\n        <Text style={s.kicker}>GATE DESK</Text>\n        <Text accessibilityLiveRegion=\"polite\" style={{color:\"white\",fontSize:16,fontWeight:\"700\"}}>{online?\"Online\":\"Offline\"} \u00b7 {pending} pending \u00b7 {failed} failed</Text>\n        {!online&&<Text style={{color:\"white\"}}>Gate and parcel updates need a connection.</Text>}\n"
      ],
      [
        82,
        1,
        ""
      ],
      [
        111,
        0,
        "      <Text style={s.section}>Duty status</Text>\n      <GuardPosition />\n"
      ],
      [
        153,
        0,
        "\nfunction Parcels({back}:{back:()=>void}){\n const guard=true;\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n const [phone,number]=useState(\"\"),[courier,company]=useState(\"\"),[tracking,ref]=useState(\"\"),[search,find]=useState(\"\");\n const field={backgroundColor:\"white\",padding:12,borderRadius:8};\n async function run(path=\"\",body?:object){\n  wait(true);note(\"\");\n  try{\n    const result=await api<any[]>(\"/me/parcels\"+path,body?{method:\"POST\",body:JSON.stringify(body)}:{});\n    set(result);\n    if(body){note(path?\"Status updated.\":\"Parcel logged.\");find(\"\");number(\"\");company(\"\");ref(\"\");}\n  }catch{note(\"Unable to confirm. Refresh first, then check the registered number, courier and unique reference.\");}\n  finally{wait(false);}\n }\n useEffect(()=>{void run();},[]);\n function log(){\n  let n=phone.replace(/[ ()-]/g,\"\");\n  if(/^0[789][0-9]{9}$/.test(n))n=\"+234\"+n.slice(1);\n  if(!/^[+][1-9][0-9]{7,14}$/.test(n)||courier.trim().length<2||!/^[-a-zA-Z0-9._/]{3,64}$/.test(tracking.trim()))return Alert.alert(\"Check details\",\"Use the registered mobile number, courier name and a reference of 3\u201364 letters, digits or . _ / -\");\n  const draft={phone:n,courier:courier.trim(),tracking:tracking.trim()};\n  Alert.alert(\"Check delivery details\",draft.courier+\" \u00b7 \"+draft.tracking+\" \u00b7 \"+n,[{text:\"Edit\"},{text:\"Log parcel\",onPress:()=>void run(\"\",draft)}]);\n }\n const visible=rows.filter(x=>[x.recipient,x.tracking,x.courier].join(\" \").toLowerCase().includes(search.trim().toLowerCase()));\n return <ScrollView style={{backgroundColor:\"#eef3f7\"}} contentContainerStyle={{padding:20,paddingTop:56,paddingBottom:110,gap:12}}>\n <TouchableOpacity onPress={back}><Text style={{paddingVertical:10}}>\u2190 Back</Text></TouchableOpacity>\n <Text style={{fontSize:24,fontWeight:\"700\"}}>{guard?\"Parcel desk\":\"My parcels\"}</Text>\n {guard&&<><Text>Log an arrival using the recipient\u2019s registered number. Do not enter a pickup PIN.</Text>\n <TextInput style={field} placeholder=\"Registered phone\" keyboardType=\"phone-pad\" value={phone} onChangeText={number} maxLength={24}/>\n <TextInput style={field} placeholder=\"Courier\" value={courier} onChangeText={company} maxLength={60}/>\n <TextInput style={field} placeholder=\"Tracking or desk reference\" value={tracking} onChangeText={ref} maxLength={64}/>\n <TouchableOpacity disabled={busy} onPress={log}><Text style={{padding:12,backgroundColor:\"#fac052\"}}>Log arrival</Text></TouchableOpacity>\n <Text>Awaiting pickup and handovers from the last seven days</Text></>}\n <TouchableOpacity disabled={busy} onPress={()=>run()}><Text style={{padding:12,color:\"white\",backgroundColor:\"#163753\"}}>{busy?\"Updating\u2026\":\"Refresh parcels\"}</Text></TouchableOpacity>\n {!!msg&&<Text accessibilityLiveRegion=\"polite\">{msg}</Text>}\n <TextInput style={field} placeholder=\"Search parcels\" value={search} onChangeText={find}/>\n {!busy&&!msg&&!visible.length&&<Text>No matching parcels.</Text>}\n {visible.map(x=><View key={x.id} style={field}>\n <Text style={{fontWeight:\"700\"}}>{x.courier} \u00b7 {x.tracking}</Text>\n {guard&&<Text>{x.recipient}</Text>}\n <Text>Arrived: {new Date(x.arrived).toLocaleString()}</Text>\n <Text>{x.handed?\"Handed over: \"+new Date(x.handed).toLocaleString():\"Awaiting pickup\"}</Text>\n {!!x.confirmed&&<Text>Receipt confirmed: {new Date(x.confirmed).toLocaleString()}</Text>}\n {(guard?!x.handed:!!x.handed&&!x.confirmed)&&<TouchableOpacity disabled={busy} onPress={()=>Alert.alert(guard?\"Already handed to the verified recipient?\":\"Have you received this parcel?\",x.courier+\" \u00b7 \"+x.tracking,[{text:\"Back\"},{text:\"Confirm\",onPress:()=>void run(\"/\"+x.id+(guard?\"/hand\":\"/confirm\"),{})}])}><Text style={{padding:12,color:\"#145682\"}}>{guard?\"Record handover\":\"Confirm receipt\"}</Text></TouchableOpacity>}\n </View>)}</ScrollView>\n}\n\nfunction GateRegister({back}:{back:()=>void}){\n const guard=true, [tab,change]=useState(\"STAFF\"),[data,set]=useState<any>({rows:[]}),[busy,wait]=useState(false),[error,fail]=useState(\"\");\n const [label,L]=useState(\"\"),[detail,D]=useState(\"\"),[start,S]=useState(\"8\"),[end,E]=useState(\"18\"),[days,Y]=useState(\"12345\"),[mins,M]=useState(\"60\"),[q,Q]=useState(\"\");\n const locked=useRef(false);\n async function request(body?:any){\n  if(locked.current)return;locked.current=true;wait(true);fail(\"\");\n  try{const res=await api<any>(\"/me/gate\"+(body?.action?\"/change\":\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{});\n   set(res);if(body&&!body.action){L(\"\");D(\"\");Q(\"\");}\n  }catch(e){fail((e as Error).message);set({rows:[]});}finally{wait(false);locked.current=false;}\n }\n useEffect(()=>{request();const timer=setInterval(()=>request(),60000);return ()=>clearInterval(timer);},[]);\n const note=tab===\"NOTE\",round=tab===\"ROUND\",car=tab===\"CAR\",canAdd=!guard||note||(round&&data.supervisor);\n const button=(name:string,fn:()=>void,selected=true)=><TouchableOpacity key={name} accessibilityRole=\"button\" disabled={busy} onPress={fn} style={{padding:12,margin:3,borderRadius:12,backgroundColor:selected?\"#09594e\":\"#e2eeec\"}}><Text style={{fontWeight:\"700\",color:selected?\"white\":\"#114940\"}}>{name}</Text></TouchableOpacity>;\n const field=(name:string,value:string,setter:(v:string)=>void)=><View style={{marginVertical:5}}><Text style={{color:\"#365b55\"}}>{name}</Text><TextInput accessibilityLabel={name} value={value} onChangeText={setter} style={{borderWidth:1,borderColor:\"#bdd4d0\",color:\"#123832\",backgroundColor:\"white\",padding:11,borderRadius:10}}/></View>;\n const act=(r:any,action:string)=>Alert.alert(action===\"PARK\"?\"Approve parking?\":action===\"UNPARK\"?\"Withdraw parking?\":action===\"IN\"?\"Identity and permission verified?\":action===\"OUT\"?\"Confirm departure\":action===\"ACK\"?\"Accept handover?\":\"Cancel future access?\",r.label,[{text:\"Cancel\"},{text:\"Confirm\",onPress:()=>request({id:r.id,version:r.version,action,scan:\"\"})}]);\n const [perm,ask]=useCameraPermissions(),[target,focus]=useState<any>(null);\n if(target)return <View style={{flex:1}}><CameraView style={{flex:1}} barcodeScannerSettings={{barcodeTypes:[\"qr\"]}} onBarcodeScanned={({data})=>{focus(null);request({id:target.id,version:target.version,action:\"SCAN\",scan:data});}}/>{button(\"Cancel\",()=>focus(null))}</View>;\n const rows=data.rows.filter((r:any)=>r.kind===tab&&(r.label+\" \"+r.detail+\" \"+r.author).toLowerCase().includes(q.trim().toLowerCase()));\n return <ScrollView style={{backgroundColor:\"#f2f7f6\"}} contentContainerStyle={{padding:18,paddingBottom:80}} keyboardShouldPersistTaps=\"handled\">\n <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>{button(\"\u2039 Home\",back,false)}{button(busy?\"Updating\u2026\":\"Refresh\",()=>request(),false)}</View>\n <Text style={{fontSize:26,fontWeight:\"800\",marginVertical:12,color:\"#133834\"}}>{guard?\"Gate register\":\"Staff & vehicles\"}</Text>\n <View style={{flexDirection:\"row\",flexWrap:\"wrap\"}}>{(guard?[[\"STAFF\",\"Staff\"],[\"CAR\",\"Vehicles\"],[\"NOTE\",\"Handover\"],[\"ROUND\",\"Patrols\"]]:[[\"STAFF\",\"Staff\"],[\"CAR\",\"Vehicles\"]]).map(([k,n])=>button(n,()=>{change(k);L(\"\");D(\"\");Q(\"\");},tab===k))}</View>\n {!!error&&<Text style={{color:\"#ad2929\"}}>{error} \u00b7 Refresh before continuing.</Text>}\n {guard&&<Text style={{marginVertical:8}}>Check identity and estate permission separately. Registration alone does not authorise entry.</Text>}\n {guard&&data.rows.some((r:any)=>r.kind===\"ROUND\"&&r.late&&!r.closed)&&<Text style={{color:\"#aa3700\",fontWeight:\"700\"}}>Overdue patrol \u00b7 open Patrols</Text>}\n {field(\"Find a record\",q,Q)}\n {!rows.length&&!error&&!busy&&<Text>No matching records</Text>}\n {rows.map((r:any)=><View key={r.id} style={{padding:15,marginVertical:6,borderRadius:14,backgroundColor:\"white\"}}>\n <Text style={{fontSize:17,fontWeight:\"700\",color:\"#173934\"}}>{r.label} \u00b7 {r.author}</Text><Text>{r.detail}</Text>\n {round?<Text style={{color:r.late&&!r.closed?\"#b12404\":\"#334e48\"}}>{r.closed?(Date.parse(r.changed)>Date.parse(r.due)?\"Completed late\":\"Completed\"):r.late?\"OVERDUE\":\"Due\"} \u00b7 {new Date(r.due).toLocaleString()}</Text>:!note&&<Text>{r.start_hour}:00\u2013{r.end_hour}:00 WAT \u00b7 {r.days.split(\"\").map((x:string)=>[\"\",\"Mon\",\"Tue\",\"Wed\",\"Thu\",\"Fri\",\"Sat\",\"Sun\"][Number(x)]).join(\" \")} \u00b7 {r.inside?\"Inside\":\"Outside\"}</Text>}\n <Text>{r.closed?(note?\"Acknowledged\":round?\"Scanned\":\"Revoked\"):\"Updated\"} \u00b7 {new Date(r.changed).toLocaleString()}</Text>\n {car&&!r.closed&&<Text>{r.parking?\"Parking approved\":\"No parking permission\"}</Text>}\n {car&&data.supervisor&&!r.closed&&button(r.parking?\"Withdraw parking\":\"Approve parking\",()=>act(r,r.parking?\"UNPARK\":\"PARK\"),false)}\n {!guard&&!r.closed&&button(\"Revoke\",()=>act(r,\"REVOKE\"),false)}\n {guard&&!round&&!note&&(!r.closed||r.inside)&&button(r.inside?\"Record exit\":\"Record arrival\",()=>act(r,r.inside?\"OUT\":\"IN\"))}\n {note&&!r.closed&&button(\"Acknowledge handover\",()=>act(r,\"ACK\"))}\n {round&&!r.closed&&button(\"Scan checkpoint\",async()=>{if(perm?.granted||(await ask()).granted)focus(r);else Alert.alert(\"Camera permission required\");})}\n </View>)}\n {canAdd&&<View style={{marginTop:18}}><Text style={{fontSize:19,fontWeight:\"700\"}}>{note?\"Leave a shift note\":round?\"Schedule a checkpoint\":car?\"Register a vehicle\":\"Register staff\"}</Text>\n {field(note?\"Subject\":round?\"Checkpoint ID\":car?\"Number plate\":\"Full name\",label,L)}\n {field(note?\"Outstanding work\":round?\"Patrol instructions\":car?\"Vehicle description\":\"Role\",detail,D)}\n {round? <>{field(\"Due in minutes (1\u20131440)\",mins,M)}<Text>Place a QR containing exactly NEXUS:{label.trim()} at the checkpoint. A scan records a check-in, not proof of location.</Text></>:!note&&<>{field(\"Days (1 Monday to 7 Sunday, e.g. 12345)\",days,Y)}{field(\"Start hour WAT (0\u201323)\",start,S)}{field(\"End hour WAT (1\u201324)\",end,E)}</>}\n {button(\"Save\",()=>request({kind:tab,label,detail,start:note||round?0:Number(start),end:note||round?24:Number(end),days:note||round?\"1234567\":days,minutes:round?Number(mins):60}))}</View>}\n </ScrollView>\n}\n\nfunction EstateDesk({back,resident}:{back:()=>void;resident:boolean}){\n const guard=true,[tab,K]=useState(guard?\"MOVE\":\"UTILITY\"),[rows,set]=useState<any[]>([]),[title,T]=useState(\"\"),[details,D]=useState(\"\"),[day,Y]=useState(\"\"),[query,Q]=useState(\"\"),[busy,B]=useState(false),[msg,M]=useState(\"\");\n const lock=useRef(false);\n async function load(body?:any){\n  if(lock.current)return;lock.current=true;B(true);M(\"\");\n  try{set(await api<any[]>(\"/me/desk\"+(body?.id?\"/decision\":\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{}));if(body){T(\"\");D(\"\");Y(\"\");Q(\"\");M(\"Saved.\");}}\n  catch(e){set([]);M((e as Error).message);}finally{lock.current=false;B(false);}\n }\n useEffect(()=>{load();const sub=AppState.addEventListener(\"change\",state=>{if(state===\"active\")load();});const timer=setInterval(()=>load(),60000);return ()=>{sub.remove();clearInterval(timer);};},[]);\n const btn=(name:string,fn:()=>void,on=true)=><TouchableOpacity key={name} accessibilityRole=\"button\" disabled={busy} onPress={fn} style={{backgroundColor:on?\"#124c49\":\"#dbeae7\",borderRadius:12,padding:12,margin:3}}><Text style={{fontWeight:\"700\",color:on?\"white\":\"#164845\"}}>{name}</Text></TouchableOpacity>;\n const field=(text:string,v:string,fn:(v:string)=>void)=><View style={{marginVertical:6}}><Text>{text}</Text><TextInput accessibilityLabel={text} value={v} onChangeText={fn} style={{backgroundColor:\"white\",borderColor:\"#aac5be\",borderWidth:1,padding:12,borderRadius:10,color:\"#122c32\"}}/></View>;\n const move=tab===\"MOVE\",lost=tab===\"LOST\"||tab===\"FOUND\";\n const filtered=rows.filter(r=>r.kind===tab&&(r.title+\" \"+r.details+\" \"+(r.author||\"\")).toLowerCase().includes(query.trim().toLowerCase()));\n return <ScrollView keyboardShouldPersistTaps=\"handled\" style={{backgroundColor:\"#f3f7f5\"}} contentContainerStyle={{padding:18,paddingBottom:80}}>\n <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>{btn(\"\u2039 Home\",back,false)}{btn(\"Refresh\",()=>load(),false)}</View>\n <Text style={{fontSize:25,fontWeight:\"800\",color:\"#12394a\",marginVertical:12}}>{guard?\"Today\u2019s approved moves\":\"Estate desk\"}</Text>\n {guard?<Text>Refresh before release. Check identity, unit and items against the approval. Dates use WAT.</Text>:<View style={{flexDirection:\"row\",flexWrap:\"wrap\"}}>{[[\"UTILITY\",\"Utilities\"],[\"LOST\",\"Lost\"],[\"FOUND\",\"Found\"],[\"PRO\",\"Directory\"],...(resident?[[\"MOVE\",\"Moving\"]]:[])].map(([k,n])=>btn(n,()=>{K(k);Q(\"\");T(\"\");D(\"\");Y(\"\");M(\"\");},tab===k))}</View>}\n {lost&&<Text>Visible to your estate. Keep identifying details private. Contact management to prove ownership and collect an item.</Text>}\n {field(\"Search this list\",query,Q)}\n <Text accessibilityLiveRegion=\"polite\">{busy?\"Updating\u2026\":msg||(!filtered.length?\"No matching records\":\"\")}</Text>\n {filtered.map(r=><View key={r.id} style={{backgroundColor:\"white\",borderRadius:15,padding:16,marginVertical:6}}>\n <Text style={{fontSize:17,fontWeight:\"700\",color:\"#164845\"}}>{r.title}</Text>\n {move&&<Text>{r.author} \u00b7 {r.state}</Text>}{!!r.day&&<Text>{r.day} \u00b7 WAT</Text>}<Text style={{marginVertical:7}}>{r.details}</Text>\n {!!r.phone&&btn(\"Call \"+r.phone,()=>Linking.openURL(\"tel:\"+r.phone).catch(()=>Alert.alert(\"Cannot open dialler\")))}\n {r.mine&&r.state!==\"DECLINED\"&&btn(move?\"Withdraw request\":\"Mark resolved\",()=>Alert.alert(\"Close this record?\",r.title,[{text:\"Cancel\"},{text:\"Confirm\",onPress:()=>load({id:r.id,state:\"CLOSED\"})}]),false)}\n </View>)}\n {!guard&&(move||lost)&&<View style={{marginTop:16}}>\n <Text style={{fontSize:18,fontWeight:\"700\"}}>{move?\"Request moving clearance\":\"Report a \"+tab.toLowerCase()+\" item\"}</Text>\n {field(move?\"Move in / out and unit\":\"Item\",title,T)}\n {field(move?\"Items, vehicle and time (WAT)\":\"General description, location and date\",details,D)}\n {move&&field(\"Moving date (YYYY-MM-DD)\",day,Y)}\n {btn(move?\"Send for approval\":\"Post to estate\",()=>load({kind:tab,title,details,day,phone:\"\"}))}\n </View>}\n </ScrollView>\n}\n"
      ]
    ]
  ],
  "api/src/me/me.controller.ts": [
    "13c590f346cdb6d5385909f4eabb247e75e195f9f7edc92639eddd09645cc2ee",
    [
      [
        6,
        0,
        "import { Roles } from \"../auth/decorators/roles.decorator\";\nimport { ParseUUIDPipe } from \"@nestjs/common\";\nimport {IsString,IsUUID,Length,Matches} from \"class-validator\";\nimport {IsInt,Min,Max,IsArray,ArrayMinSize,ArrayMaxSize} from \"class-validator\";\nimport {Equals,IsIn} from \"class-validator\";\nclass ListingDto{\n @IsString() @Length(3,80) title!:string;\n @IsString() @Length(5,600) details!:string;\n @IsInt() @Min(0) @Max(999999999) naira!:number;\n @IsString() expectedPhone!:string;\n @Equals(true) sharePhone!:boolean;\n}\nclass ListingStateDto{ @IsIn([\"SOLD\",\"REMOVED\"]) state!:\"SOLD\"|\"REMOVED\"; }\nclass ParcelDto{\n @Matches(/^\\+[1-9]\\d{7,14}$/) phone!:string;\n @IsString() @Length(2,60) courier!:string;\n @Matches(/^[a-zA-Z0-9._/-]{3,64}$/) tracking!:string;\n}\nclass FacilityDto{\n @IsString() @Length(2,70) name!:string;\n @IsInt() @Min(0) @Max(23) opens!:number;\n @IsInt() @Min(1) @Max(24) shuts!:number;\n}\nclass SlotDto{\n @IsUUID() space!:string;\n @Matches(/^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:00:00.000Z$/) starts!:string;\n}\nclass PollDto{\n @IsString() @Length(5,180) question!:string;\n @IsArray() @ArrayMinSize(2) @ArrayMaxSize(6) @IsString({each:true}) @Length(1,80,{each:true}) choices!:string[];\n @IsInt() @Min(1) @Max(720) hours!:number;\n}\nclass VoteDto{ @IsInt() @Min(0) @Max(5) choice!:number; }\nclass Bill {\n  @IsUUID() unitId!:string;\n  @IsString() @Length(2,90) label!:string;\n  @Matches(/^[0-9]{1,9}(?:[.][0-9]{1,2})?$/) amount!:string;\n  @Matches(/^[0-9]{4}-[0-9]{2}-[0-9]{2}$/) date!:string;\n}\nclass GateDraft {\n @IsIn([\"STAFF\",\"CAR\",\"NOTE\",\"ROUND\"]) kind!:string;\n @IsString() @Length(2,80) label!:string;\n @IsString() @Length(2,400) detail!:string;\n @IsInt() @Min(0) @Max(23) start!:number;\n @IsInt() @Min(1) @Max(24) end!:number;\n @Matches(/^[1-7]{1,7}$/) days!:string;\n @IsInt() @Min(1) @Max(1440) minutes!:number;\n}\nclass GateChange {\n @IsUUID() id!:string;\n @IsInt() @Min(0) version!:number;\n @IsIn([\"IN\",\"OUT\",\"REVOKE\",\"ACK\",\"SCAN\",\"PARK\",\"UNPARK\"]) action!:string;\n @IsString() @Length(0,120) scan!:string;\n}\nclass DeskDraft {\n @IsIn([\"UTILITY\",\"PRO\",\"MOVE\",\"LOST\",\"FOUND\"]) kind!:string;\n @IsString() @Length(2,90) title!:string;\n @IsString() @Length(4,500) details!:string;\n @IsString() @Length(0,10) day!:string;\n @IsString() @Length(0,16) phone!:string;\n}\nclass DeskDecision {\n @IsUUID() id!:string;\n @IsIn([\"APPROVED\",\"DECLINED\",\"CLOSED\"]) state!:string;\n}\n"
      ],
      [
        9,
        0,
        "  @Get(\"desk\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\",\"GUARD\",\"SUPERVISOR\")\n  desk(@CurrentUser() u:AuthUser){return this.me.desk(u);}\n  @Post(\"desk\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  postDesk(@CurrentUser() u:AuthUser,@Body() b:DeskDraft){return this.me.desk(u,b);}\n  @Post(\"desk/decision\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  decideDesk(@CurrentUser() u:AuthUser,@Body() b:DeskDecision){return this.me.desk(u,b);}\n  @Get(\"gate\") @Roles(\"GUARD\",\"SUPERVISOR\",\"RESIDENT\")\n  gate(@CurrentUser() u:AuthUser){return this.me.gate(u);}\n  @Post(\"gate\") @Roles(\"GUARD\",\"SUPERVISOR\",\"RESIDENT\")\n  registerGate(@CurrentUser() u:AuthUser,@Body() b:GateDraft){return this.me.gate(u,b);}\n  @Post(\"gate/change\") @Roles(\"GUARD\",\"SUPERVISOR\",\"RESIDENT\")\n  changeGate(@CurrentUser() u:AuthUser,@Body() b:GateChange){return this.me.gate(u,b);}\n  @Get(\"market\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  market(@CurrentUser() u:AuthUser){return this.me.market(u);}\n  @Post(\"market\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\")\n  publishItem(@CurrentUser() u:AuthUser,@Body() b:ListingDto){return this.me.market(u,{title:b.title,details:b.details,naira:b.naira,sharePhone:b.sharePhone,expectedPhone:b.expectedPhone});}\n  @Post(\"market/:id\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  changeItem(@CurrentUser() u:AuthUser,@Param(\"id\",ParseUUIDPipe) id:string,@Body() b:ListingStateDto){return this.me.market(u,{id,state:b.state});}\n  @Get(\"parcels\") @Roles(\"GUARD\",\"SUPERVISOR\",\"RESIDENT\",\"HOUSEHOLD_MEMBER\")\n  parcels(@CurrentUser() u:AuthUser){return this.me.parcels(u);}\n  @Post(\"parcels\") @Roles(\"GUARD\",\"SUPERVISOR\")\n  receive(@CurrentUser() u:AuthUser,@Body() b:ParcelDto){return this.me.parcels(u,{phone:b.phone,courier:b.courier,tracking:b.tracking});}\n  @Post(\"parcels/:id/hand\") @Roles(\"GUARD\",\"SUPERVISOR\")\n  hand(@CurrentUser() u:AuthUser,@Param(\"id\",ParseUUIDPipe) id:string){return this.me.parcels(u,{id,hand:true});}\n  @Post(\"parcels/:id/confirm\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\")\n  confirmParcel(@CurrentUser() u:AuthUser,@Param(\"id\",ParseUUIDPipe) id:string){return this.me.parcels(u,{id,hand:false});}\n  @Get(\"facilities\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  facilities(@CurrentUser() u:AuthUser){return this.me.facilities(u);}\n  @Post(\"facilities\") @Roles(\"ESTATE_ADMIN\")\n  facility(@CurrentUser() u:AuthUser,@Body() b:FacilityDto){return this.me.facilities(u,{name:b.name,opens:b.opens,shuts:b.shuts});}\n  @Post(\"facilities/book\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\")\n  book(@CurrentUser() u:AuthUser,@Body() b:SlotDto){return this.me.facilities(u,{space:b.space,starts:b.starts});}\n  @Post(\"facilities/:id/cancel\") @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\")\n  cancelSlot(@CurrentUser() u:AuthUser,@Param(\"id\",ParseUUIDPipe) id:string){return this.me.facilities(u,{cancel:id});}\n  @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\",\"ESTATE_ADMIN\") @Get(\"polls\")\n  polls(@CurrentUser() u:AuthUser){return this.me.polls(u);}\n  @Roles(\"ESTATE_ADMIN\") @Post(\"polls\")\n  publish(@CurrentUser() u:AuthUser,@Body() dto:PollDto){return this.me.polls(u,{question:dto.question,choices:dto.choices,hours:dto.hours});}\n  @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\") @Post(\"polls/:id/vote\")\n  vote(@CurrentUser() u:AuthUser,@Param(\"id\",ParseUUIDPipe) id:string,@Body() dto:VoteDto){return this.me.polls(u,{id,choice:dto.choice});}\n  @Get(\"dues\") @Roles(\"RESIDENT\")\n  dues(@CurrentUser() u:AuthUser){return this.me.ledger(u,u.userId);}\n  @Get(\"dues/:resident\") @Roles(\"ESTATE_ADMIN\")\n  bills(@CurrentUser() u:AuthUser,@Param(\"resident\",ParseUUIDPipe) id:string){return this.me.ledger(u,id);}\n  @Post(\"dues/:resident\") @Roles(\"ESTATE_ADMIN\")\n  bill(@CurrentUser() u:AuthUser,@Param(\"resident\",ParseUUIDPipe) id:string,@Body() dto:Bill){return this.me.ledger(u,id,dto);}\n  @Post(\"dues/:resident/:charge/paid\") @Roles(\"ESTATE_ADMIN\")\n  paid(@CurrentUser() u:AuthUser,@Param(\"resident\",ParseUUIDPipe) id:string,@Param(\"charge\",ParseUUIDPipe) charge:string){return this.me.ledger(u,id,charge);}\n"
      ]
    ]
  ],
  "api/src/me/me.service.ts": [
    "198a5165a4c9a646db12a5c9d3b93fa016842e1518583ed0c69faf76ec071f00",
    [
      [
        0,
        1,
        "import { AuthUser, requireEstate } from \"../auth/types\";\nimport {randomUUID} from \"node:crypto\";\nimport { ForbiddenException, ConflictException, BadRequestException, Injectable, NotFoundException } from \"@nestjs/common\";\n"
      ],
      [
        3,
        0,
        "import {NotificationsService} from \"../notifications/notifications.service\";\n"
      ],
      [
        5,
        0,
        "  constructor(private readonly alerts:NotificationsService){}\n  async desk(u:AuthUser & {impersonatedBy?:string|null},op?:{kind:string;title:string;details:string;day:string;phone:string}|{id:string;state:string}){\n    const e=requireEstate(u),admin=u.role===\"ESTATE_ADMIN\",guard=[\"SUPERVISOR\",\"GUARD\"].includes(u.role);\n    if(!u.userId||u.impersonatedBy||(!admin&&!guard&&![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role))||(guard&&op))throw new ForbiddenException();\n    const today=new Date(Date.now()+3600000).toISOString().slice(0,10);\n    const result=await withTenant(e,async tx=>{\n      const active={estateId:e,status:\"ACTIVE\" as const,deletedAt:null};\n      if((await tx.user.findFirst({where:{...active,id:u.userId},select:{role:true}}))?.role!==u.role)throw new ForbiddenException();\n      let targets:string[]=[];\n      if(op){\n        const id=\"id\" in op?op.id:randomUUID();\n        if(\"kind\" in op){\n          const k=op.kind,t=op.title.trim(),d=op.details.trim(),date=[\"UTILITY\",\"MOVE\"].includes(k);\n          if(!(admin?[\"UTILITY\",\"PRO\"]:u.role===\"RESIDENT\"?[\"MOVE\",\"LOST\",\"FOUND\"]:[\"LOST\",\"FOUND\"]).includes(k))throw new ForbiddenException();\n          if(k===\"MOVE\"&&!await tx.householdMember.findFirst({where:{estateId:e,userId:u.userId,unit:{estateId:e,deletedAt:null}}}))throw new ForbiddenException();\n          if(t.length<2||d.length<4||date&&(!/^\\d{4}-\\d{2}-\\d{2}$/.test(op.day)||op.day<today||!Number.isFinite(Date.parse(op.day))||new Date(op.day).toISOString().slice(0,10)!==op.day)||k===\"PRO\"&&!/^\\+?[0-9]{7,15}$/.test(op.phone))throw new BadRequestException(\"Check title, details, date and business number\");\n          await tx.$executeRaw`INSERT INTO nexus_desk(id,estate_id,author,kind,title,details,day,phone,state)\n            VALUES(${id}::uuid,${e}::uuid,${u.userId}::uuid,${k},${t},${d},${date?op.day:null}::date,${k===\"PRO\"?op.phone:null},${k===\"MOVE\"?\"PENDING\":\"OPEN\"})`;\n          if(k===\"UTILITY\")targets=(await tx.user.findMany({where:{...active,role:{in:[\"RESIDENT\",\"HOUSEHOLD_MEMBER\"]}},select:{id:true}})).map(x=>x.id);\n        }else{\n          const [changed]=await tx.$queryRaw<any[]>`UPDATE nexus_desk SET state=${op.state} WHERE estate_id=${e}::uuid AND id=${id}::uuid AND\n          ((${admin}::boolean AND kind='MOVE' AND state='PENDING' AND day>=${today}::date AND ${op.state}::text IN ('APPROVED','DECLINED'))\n          OR (${op.state}::text='CLOSED' AND state IN ('OPEN','PENDING','APPROVED') AND (${admin}::boolean OR author=${u.userId}::uuid)))\n          RETURNING author,kind`;\n          if(!changed)throw new ConflictException(\"Not available. Refresh and try again.\");\n          if(admin&&changed.kind===\"MOVE\")targets=[changed.author];\n        }\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action:\"DESK_\"+(\"kind\" in op?op.kind:op.state),entityType:\"EstateDesk\",entityId:id}});\n      }\n      const rows=await tx.$queryRaw<any[]>`SELECT x.id,x.kind,x.title,x.details,x.phone,x.state,to_char(x.day,'YYYY-MM-DD') AS day,x.author=${u.userId}::uuid AS mine,\n        CASE WHEN ${admin||guard}::boolean THEN r.name END AS author\n        FROM nexus_desk x JOIN \"User\" r ON r.id=x.author AND r.\"estateId\"=x.estate_id\n        WHERE x.estate_id=${e}::uuid AND x.state<>'CLOSED' AND\n        (${admin}::boolean OR (${guard}::boolean AND x.kind='MOVE' AND x.state='APPROVED' AND x.day=${today}::date AND r.status='ACTIVE' AND r.\"deletedAt\" IS NULL)\n        OR (${!guard}::boolean AND (x.kind<>'MOVE' OR x.author=${u.userId}::uuid) AND (x.kind<>'UTILITY' OR x.day>=${today}::date)))\n        ORDER BY (x.state='PENDING') DESC,x.day ASC NULLS LAST,x.created DESC`;\n      return {rows,targets};\n    });\n    if(result.targets.length)void this.alerts.notifyMany(e,result.targets,{title:\"Estate services\",body:op&&\"kind\" in op?\"A utility schedule was posted.\":\"Your moving request has been updated.\"}).catch(()=>{});\n    return result.rows;\n  }\n  async gate(u:AuthUser & {impersonatedBy?:string|null},op?:{kind:string;label:string;detail:string;start:number;end:number;days:string;minutes:number}|{id:string;version:number;action:string;scan:string}){\n    const e=requireEstate(u), staff=[\"SUPERVISOR\",\"GUARD\"].includes(u.role);\n    if(!u.userId||u.impersonatedBy||(!staff&&u.role!==\"RESIDENT\"))throw new ForbiddenException();\n    const result=await withTenant(e,async tx=>{\n      const active={estateId:e,status:\"ACTIVE\" as const,deletedAt:null};\n      const actor=await tx.user.findFirst({where:{...active,id:u.userId},select:{role:true}});\n      if(actor?.role!==u.role)throw new ForbiddenException();\n      const linked=async(userId:string)=>!!await tx.householdMember.findFirst({where:{estateId:e,userId,user:{...active,role:\"RESIDENT\"},unit:{estateId:e,deletedAt:null}}});\n      if(!staff&&!await linked(u.userId))throw new ForbiddenException();\n      let notice=\"\";\n      if(op){\n        const id=\"id\" in op?op.id:randomUUID();\n        if(\"kind\" in op){\n          const k=op.kind, label=k===\"CAR\"?op.label.toUpperCase().replace(/[ -]/g,\"\"):op.label.trim(), detail=op.detail.trim();\n          if(!(staff?(k===\"NOTE\"||(k===\"ROUND\"&&u.role===\"SUPERVISOR\")):[\"CAR\",\"STAFF\"].includes(k)))throw new ForbiddenException();\n          if(label.length<2||detail.length<2||op.start>=op.end||(k===\"CAR\"&&!/^[A-Z0-9]{4,14}$/.test(label)))throw new BadRequestException(\"Check name, plate, details and hours\");\n          const count=await tx.$executeRaw`INSERT INTO nexus_gate(id,estate_id,owner_id,kind,label,detail,start_hour,end_hour,days,due)\n            VALUES(${id}::uuid,${e}::uuid,${u.userId}::uuid,${k},${label},${detail},${op.start},${op.end},${op.days},\n            CASE WHEN ${k}::text='ROUND' THEN now()+${op.minutes}::int*interval '1 minute' END) ON CONFLICT DO NOTHING`;\n          if(!count)throw new ConflictException(\"Already registered. Contact management.\");\n        }else{\n          const [row]=await tx.$queryRaw<any[]>`SELECT *, (extract(isodow from localtime_at)::int::text=ANY(string_to_array(days,NULL))\n            AND extract(hour from localtime_at)>=start_hour AND extract(hour from localtime_at)<end_hour) AS allowed\n            FROM nexus_gate CROSS JOIN (SELECT now() AT TIME ZONE 'Africa/Lagos' AS localtime_at) clock\n            WHERE estate_id=${e}::uuid AND id=${id}::uuid AND version=${op.version} FOR UPDATE OF nexus_gate`;\n          if(!row)throw new ConflictException(\"Refresh to see the latest status\");\n          const a=op.action, register=[\"STAFF\",\"CAR\"].includes(row.kind);\n          if(a===\"REVOKE\"&&register&&!staff&&row.owner_id===u.userId&&!row.closed)row.closed=true;\n          else if(u.role===\"SUPERVISOR\"&&row.kind===\"CAR\"&&!row.closed&&((a===\"PARK\"&&!row.parking)||(a===\"UNPARK\"&&row.parking)))row.parking=a===\"PARK\";\n          else if(staff&&register&&a===\"IN\"&&!row.closed&&!row.inside&&row.allowed&&await linked(row.owner_id))row.inside=true;\n          else if(staff&&register&&a===\"OUT\"&&row.inside)row.inside=false;\n          else if(staff&&a===\"ACK\"&&row.kind===\"NOTE\"&&!row.closed&&row.owner_id!==u.userId)row.closed=true;\n          else if(staff&&a===\"SCAN\"&&row.kind===\"ROUND\"&&!row.closed&&op.scan===\"NEXUS:\"+row.label)row.closed=true;\n          else throw new ForbiddenException(\"Check the schedule, checkpoint or current status\");\n          await tx.$executeRaw`UPDATE nexus_gate SET parking=${row.parking},inside=${row.inside},closed=${row.closed},changed=now(),version=version+1 WHERE estate_id=${e}::uuid AND id=${id}::uuid`;\n          if(register&&staff&&(a===\"IN\"||a===\"OUT\"))notice=row.owner_id;\n        }\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action:\"GATE_\"+(\"kind\" in op?op.kind:op.action),entityType:\"GateRecord\",entityId:id}});\n      }\n      const rows=await tx.$queryRaw<any[]>`SELECT g.*,r.name AS author,now()>due AS late FROM nexus_gate g JOIN \"User\" r ON r.id=g.owner_id AND r.\"estateId\"=g.estate_id\n       WHERE g.estate_id=${e}::uuid AND (${staff}::boolean OR g.owner_id=${u.userId}::uuid AND kind IN ('STAFF','CAR'))\n       AND (NOT closed OR inside OR changed>now()-interval '24 hours') ORDER BY closed, due ASC NULLS LAST,changed DESC`;\n      return {rows,notice,supervisor:u.role===\"SUPERVISOR\"};\n    });\n    if(result.notice&&op&&\"action\" in op)void this.alerts.notifyUser(e,result.notice,{title:\"Gate update\",body:op.action===\"IN\"?\"Arrival recorded. Open the gate register for details.\":\"Departure recorded. Open the gate register for details.\"}).catch(()=>{});\n    return {rows:result.rows,supervisor:result.supervisor};\n  }\n  async market(u:AuthUser & {impersonatedBy?:string|null},op?:{title:string;details:string;naira:number;sharePhone:boolean;expectedPhone:string}|{id:string;state:\"SOLD\"|\"REMOVED\"}){\n    const e=requireEstate(u),admin=u.role===\"ESTATE_ADMIN\";\n    if(!u.userId||u.impersonatedBy||(!admin&&![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role)))throw new ForbiddenException();\n    return withTenant(e,async tx=>{\n      const actor=await tx.user.findFirst({where:{id:u.userId,estateId:e,status:\"ACTIVE\",deletedAt:null},select:{role:true,phoneE164:true}});\n      if(!actor||actor.role!==u.role)throw new ForbiddenException();\n      if(op){\n        const id=\"id\" in op?op.id:randomUUID();\n        let action=\"\";\n        if(\"title\" in op){\n          if(admin||op.expectedPhone!==actor.phoneE164||op.sharePhone!==true||!/^\\+[1-9]\\d{7,14}$/.test(actor.phoneE164))throw new ForbiddenException();\n          const title=op.title.trim(),details=op.details.trim();\n          if(title.length<3||details.length<5)throw new BadRequestException();\n          action=\"LISTING_CREATED\";\n          await tx.$executeRaw`INSERT INTO nexus_listings(id,estate_id,seller,title,details,naira,contact) VALUES(${id}::uuid,${e}::uuid,${u.userId}::uuid,${title},${details},${op.naira}::int,${actor.phoneE164})`;\n        }else{\n          if(admin&&op.state!==\"REMOVED\")throw new ForbiddenException();\n          const changed=await tx.$executeRaw`UPDATE nexus_listings SET state=${op.state},contact='' WHERE estate_id=${e}::uuid AND id=${id}::uuid AND state='OPEN' AND (seller=${u.userId}::uuid OR ${admin}::boolean)`;\n          if(!changed)throw new NotFoundException();\n          action=\"LISTING_\"+op.state;\n        }\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action,entityType:\"Marketplace\",entityId:id}});\n      }\n      return tx.$queryRaw<any[]>`SELECT l.id,l.title,l.details,l.naira,l.posted,l.seller=${u.userId}::uuid AS mine,\n       CASE WHEN NOT ${admin}::boolean AND l.contact=r.\"phoneE164\" THEN l.contact END AS phone\n       FROM nexus_listings l JOIN \"User\" r ON r.id=l.seller AND r.\"estateId\"=l.estate_id\n       WHERE l.estate_id=${e}::uuid AND l.state='OPEN' AND r.status='ACTIVE' AND r.\"deletedAt\" IS NULL\n       ORDER BY l.posted DESC`;\n    });\n  }\n  async parcels(u:AuthUser & {impersonatedBy?:string|null},op?:{phone:string;courier:string;tracking:string}|{id:string;hand:boolean}){\n    const e=requireEstate(u),guard=[\"GUARD\",\"SUPERVISOR\"].includes(u.role);\n    if(!u.userId||u.impersonatedBy||(!guard&&![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role)))throw new ForbiddenException();\n    return withTenant(e,async tx=>{\n      const active={estateId:e,status:\"ACTIVE\" as const,deletedAt:null};\n      const actor=await tx.user.findFirst({where:{...active,id:u.userId},select:{role:true}});\n      if(actor?.role!==u.role)throw new ForbiddenException();\n      if(op){\n        const id=\"id\" in op?op.id:randomUUID();\n        let n=0,action=\"\";\n        if(\"phone\" in op){\n          if(!guard)throw new ForbiddenException();\n          const courier=op.courier.trim().replace(/\\s+/g,\" \");\n          if(courier.length<2)throw new BadRequestException();\n          const targets=await tx.user.findMany({where:{...active,phoneE164:op.phone,role:{in:[\"RESIDENT\",\"HOUSEHOLD_MEMBER\"]}},select:{id:true},take:2});\n          if(targets.length!==1)throw new NotFoundException(\"Check the registered number\");\n          action=\"PARCEL_RECEIVED\";\n          n=await tx.$executeRaw`INSERT INTO nexus_parcels(id,estate_id,recipient,courier,tracking) VALUES(${id}::uuid,${e}::uuid,${targets[0].id}::uuid,${courier},${op.tracking}) ON CONFLICT DO NOTHING`;\n        }else if(guard&&op.hand){\n          action=\"PARCEL_HANDED_OVER\";\n          n=await tx.$executeRaw`UPDATE nexus_parcels SET handed=now() WHERE id=${id}::uuid AND estate_id=${e}::uuid AND handed IS NULL`;\n        }else if(!guard&&!op.hand){\n          action=\"PARCEL_CONFIRMED\";\n          n=await tx.$executeRaw`UPDATE nexus_parcels SET confirmed=now() WHERE id=${id}::uuid AND estate_id=${e}::uuid AND recipient=${u.userId}::uuid AND handed IS NOT NULL AND confirmed IS NULL`;\n        }else throw new ForbiddenException();\n        if(n!==1)throw new ConflictException(\"Duplicate or unavailable parcel\");\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action,entityType:\"Parcel\",entityId:id}});\n      }\n      if(guard)return tx.$queryRaw<any[]>`SELECT p.id,p.courier,p.tracking,p.arrived,p.handed,p.confirmed,r.name AS recipient FROM nexus_parcels p JOIN \"User\" r ON r.id=p.recipient AND r.\"estateId\"=p.estate_id WHERE p.estate_id=${e}::uuid AND (p.handed IS NULL OR p.handed>now()-interval '7 days') ORDER BY (p.handed IS NULL) DESC,p.arrived DESC`;\n      return tx.$queryRaw<any[]>`SELECT id,courier,tracking,arrived,handed,confirmed FROM nexus_parcels WHERE estate_id=${e}::uuid AND recipient=${u.userId}::uuid ORDER BY arrived DESC`;\n    });\n  }\n  async facilities(u:AuthUser & {impersonatedBy?:string|null},op?:{name:string;opens:number;shuts:number}|{space:string;starts:string}|{cancel:string}){\n    const e=requireEstate(u),admin=u.role===\"ESTATE_ADMIN\";\n    if(!u.userId||u.impersonatedBy||(!admin&&![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role)))throw new ForbiddenException();\n    return withTenant(e,async tx=>{\n      const actor=await tx.user.findFirst({where:{id:u.userId,estateId:e,status:\"ACTIVE\",deletedAt:null},select:{role:true}});\n      if(actor?.role!==u.role)throw new ForbiddenException();\n      if(op){\n        const id=\"cancel\" in op?op.cancel:randomUUID();\n        let n=0,action=\"\";\n        if(\"name\" in op){\n          if(!admin)throw new ForbiddenException();\n          const name=op.name.trim().replace(/\\s+/g,\" \");\n          if(name.length<2||op.shuts<=op.opens)throw new BadRequestException();\n          action=\"FACILITY_ADDED\";\n          n=await tx.$executeRaw`INSERT INTO nexus_spaces(id,estate_id,name,opens,shuts) VALUES(${id}::uuid,${e}::uuid,${name},${op.opens}::int,${op.shuts}::int) ON CONFLICT DO NOTHING`;\n        }else if(\"space\" in op){\n          if(admin)throw new ForbiddenException();\n          const date=new Date(op.starts);\n          if(!Number.isFinite(date.getTime())||date.toISOString()!==op.starts||date.getUTCMinutes()||date.getUTCSeconds()||date.getUTCMilliseconds())throw new BadRequestException();\n          action=\"FACILITY_BOOKED\";\n          n=await tx.$executeRaw`INSERT INTO nexus_slots(id,estate_id,space_id,booked_by,starts)\n            SELECT ${id}::uuid,estate_id,id,${u.userId}::uuid,${op.starts}::timestamptz FROM nexus_spaces\n            WHERE estate_id=${e}::uuid AND id=${op.space}::uuid AND ${op.starts}::timestamptz>clock_timestamp()\n            AND ${op.starts}::timestamptz<now()+interval '7 days'\n            AND extract(hour from ${op.starts}::timestamptz AT TIME ZONE 'Africa/Lagos') BETWEEN opens AND shuts-1 ON CONFLICT DO NOTHING`;\n        }else{\n          action=\"FACILITY_CANCELLED\";\n          n=await tx.$executeRaw`UPDATE nexus_slots SET cancelled=true WHERE estate_id=${e}::uuid AND id=${id}::uuid AND NOT cancelled AND starts>clock_timestamp() AND (${admin}::boolean OR booked_by=${u.userId}::uuid)`;\n        }\n        if(n!==1)throw new ConflictException(\"Unavailable or already changed\");\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action,entityType:\"Facility\",entityId:id}});\n      }\n      const spaces=await tx.$queryRaw<any[]>`SELECT id,name,opens,shuts FROM nexus_spaces WHERE estate_id=${e}::uuid ORDER BY name`;\n      const slots=await tx.$queryRaw<any[]>`SELECT space_id AS space,starts,CASE WHEN booked_by=${u.userId}::uuid OR ${admin}::boolean THEN id END AS ticket FROM nexus_slots WHERE estate_id=${e}::uuid AND NOT cancelled AND starts+interval '1 hour'>now() ORDER BY starts`;\n      return {spaces,slots,now:new Date().toISOString()};\n    });\n  }\n  async polls(u:AuthUser & {impersonatedBy?:string|null},change?:{question:string;choices:string[];hours:number}|{id:string;choice:number}){\n    const e=requireEstate(u),admin=u.role===\"ESTATE_ADMIN\";\n    if(u.impersonatedBy||!u.userId||(!admin&&![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role)))throw new ForbiddenException();\n    return withTenant(e,async tx=>{\n      const actor=await tx.user.findFirst({where:{id:u.userId,estateId:e,deletedAt:null,status:\"ACTIVE\"},select:{role:true}});\n      if(actor?.role!==u.role)throw new ForbiddenException();\n      if(change&&\"choices\" in change){\n        if(!admin)throw new ForbiddenException();\n        const opts=change.choices.map(x=>x.trim()),q=change.question.trim(),id=randomUUID();\n        if(q.length<5||opts.some(x=>!x)||new Set(opts.map(x=>x.toLowerCase())).size!==opts.length)throw new BadRequestException(\"Check question and unique choices\");\n        await tx.$executeRaw`INSERT INTO nexus_polls(id,estate_id,question,choices,closes) VALUES(${id}::uuid,${e}::uuid,${q},${opts}::text[],now()+${change.hours}::int*interval '1 hour')`;\n        await tx.auditLog.create({data:{estateId:e,actorId:u.userId,actorRole:u.role,action:\"POLL_PUBLISHED\",entityType:\"Poll\",entityId:id}});\n      }else if(change){\n        if(admin)throw new ForbiddenException();\n        const n=await tx.$executeRaw`INSERT INTO nexus_votes(estate_id,poll_id,voter,choice)\n          SELECT estate_id,id,${u.userId}::uuid,${change.choice}::int FROM nexus_polls\n          WHERE estate_id=${e}::uuid AND id=${change.id}::uuid AND closes>clock_timestamp()\n          AND ${change.choice}::int BETWEEN 0 AND cardinality(choices)-1 ON CONFLICT DO NOTHING`;\n        if(n!==1)throw new ConflictException(\"Poll closed, already voted or unavailable\");\n      }\n      return tx.$queryRaw<any[]>`SELECT p.id,p.question,p.choices,p.closes,p.closes<=now() AS closed,\n        (SELECT choice FROM nexus_votes WHERE poll_id=p.id AND voter=${u.userId}::uuid) AS mine,\n        CASE WHEN p.closes<=now() THEN ARRAY(SELECT count(v.voter)::int FROM generate_series(0,cardinality(p.choices)-1) AS x(i)\n          LEFT JOIN nexus_votes v ON v.poll_id=p.id AND v.choice=x.i GROUP BY x.i ORDER BY x.i) END AS totals\n        FROM nexus_polls p WHERE p.estate_id=${e}::uuid ORDER BY p.created DESC LIMIT 100`;\n    });\n  }\n  async ledger(u:AuthUser & {impersonatedBy?:string|null},resident:string,change?:string|{unitId:string;label:string;amount:string;date:string}){\n    const estateId=requireEstate(u);\n    if(u.impersonatedBy || !resident || !u.userId || (u.role!==\"ESTATE_ADMIN\"&&(u.role!==\"RESIDENT\"||resident!==u.userId||change!==undefined)))throw new ForbiddenException();\n    return withTenant(estateId,async tx=>{\n      const active={estateId,deletedAt:null,status:\"ACTIVE\" as const};\n      if(!await tx.user.findFirst({where:{...active,id:u.userId,role:u.role as \"RESIDENT\"|\"ESTATE_ADMIN\"},select:{id:true}}))throw new ForbiddenException();\n      const links=await tx.householdMember.findMany({where:{estateId,userId:resident,user:{...active,role:\"RESIDENT\"},unit:{estateId,deletedAt:null}},select:{unit:{select:{id:true,label:true,block:true}}}});\n      const units=links.map(({unit})=>({id:unit.id,name:[unit.block,unit.label].filter(Boolean).join(\" \")}));\n      const ids=units.map(x=>x.id);\n      const audit=(action:string,entityId:string)=>tx.auditLog.create({data:{estateId,actorId:u.userId,actorRole:u.role,action,entityType:\"Charge\",entityId}});\n      if(typeof change===\"string\"){\n        const row=await tx.charge.findFirst({where:{estateId,id:change,unitId:{in:ids},currency:\"NGN\",status:{in:[\"UNPAID\",\"OVERDUE\"]}}});\n        if(!row||row.amountKobo<=BigInt(0))throw new ConflictException(\"Refresh the ledger\");\n        if(await tx.payment.findFirst({where:{estateId,chargeId:row.id,status:{in:[\"PENDING\",\"SUCCESSFUL\"]}}}))throw new ConflictException(\"Check existing payment\");\n        const updated=await tx.charge.updateMany({where:{estateId,id:row.id,unitId:row.unitId,status:row.status,amountKobo:row.amountKobo},data:{status:\"PAID\"}});\n        if(updated.count!==1)throw new ConflictException(\"Already updated\");\n        await tx.payment.create({data:{estateId,chargeId:row.id,payerId:resident,provider:\"MANUAL\",reference:\"NX-\"+randomUUID(),amountKobo:row.amountKobo,status:\"SUCCESSFUL\"}});\n        await audit(\"FULL_PAYMENT_RECORDED\",row.id);\n      }else if(change){\n        const label=change.label.trim(),dueDate=new Date(change.date+\"T22:59:59.999Z\");\n        const [whole,part=\"\"]=change.amount.split(\".\");\n        const amountKobo=BigInt(whole+part.padEnd(2,\"0\"));\n        if(!ids.includes(change.unitId)||label.length<2||!Number.isFinite(dueDate.getTime())||dueDate.toISOString().slice(0,10)!==change.date||amountKobo<=BigInt(0))throw new BadRequestException(\"Check unit, amount and date\");\n        const key={estateId,unitId:change.unitId,label,amountKobo,dueDate,currency:\"NGN\"};\n        await tx.$queryRaw`SELECT id FROM \"Unit\" WHERE id=${change.unitId}::uuid AND \"estateId\"=${estateId}::uuid FOR UPDATE`;\n        if(await tx.charge.findFirst({where:key}))throw new ConflictException(\"Duplicate charge\");\n        const bill=await tx.charge.create({data:key});\n        await audit(\"ESTATE_DUE_CREATED\",bill.id);\n      }\n      const rows=await tx.charge.findMany({where:{estateId,unitId:{in:ids},currency:\"NGN\"},orderBy:{createdAt:\"desc\"}});\n      const payments=await tx.payment.findMany({where:{estateId,payerId:resident,chargeId:{in:rows.map(x=>x.id)},status:\"SUCCESSFUL\"},select:{chargeId:true,reference:true,createdAt:true,amountKobo:true,provider:true}});\n      return {units,rows:rows.map(x=>{\n        const paid=payments.find(y=>y.chargeId===x.id&&y.amountKobo===x.amountKobo&&y.provider===\"MANUAL\");\n        const digits=x.amountKobo.toString().padStart(3,\"0\");\n        return {id:x.id,label:x.label,unit:units.find(v=>v.id===x.unitId)?.name,amount:digits.slice(0,-2)+\".\"+digits.slice(-2),due:x.dueDate.toISOString().slice(0,10),\n          status:x.status===\"UNPAID\"&&x.dueDate.getTime()<Date.now()?\"OVERDUE\":x.status,\n          receipt:x.status===\"PAID\"&&paid?{reference:paid.reference,recorded:paid.createdAt}:null};\n      })};\n    });\n  }\n"
      ]
    ]
  ],
  "admin/app/residents/page.tsx": [
    "5759b6d8b14d29ef02182db85fe49cbfb637fad14fd67483f06f760faef0a471",
    [
      [
        31,
        0,
        "        <section className=\"mb-5 bg-white rounded-lg border p-4\">\n          <h2 className=\"text-lg font-semibold mb-3\">Estate services</h2>\n          <Facilities/><PollPanel/><MarketReview/><EstateDesk/>\n        </section>\n        <h2 className=\"font-semibold text-lg\">Households and billing</h2>\n        <p className=\"text-sm mb-3\">Find an active resident to manage linked units, guest pass permissions and estate dues.</p>\n"
      ],
      [
        33,
        1,
        "        <div className=\"bg-white border rounded-lg overflow-x-auto\">\n"
      ],
      [
        46,
        1,
        "                    <td className=\"px-4 py-2\">{r.name}{[\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(r.role)&&r.status===\"ACTIVE\"&&<Household person={r}/>}{r.role===\"RESIDENT\"&&r.status===\"ACTIVE\"&&<Ledger resident={r}/>}</td>\n"
      ],
      [
        60,
        0,
        "\nfunction Ledger({resident}:{resident:any}){\n const [data,set]=useState<any>(),[busy,wait]=useState(false),[err,error]=useState(\"\");\n const [unitId,pick]=useState(\"\"),[label,describe]=useState(\"\"),[amount,price]=useState(\"\"),[date,due]=useState(\"\");\n async function run(action=\"\"){\n   if(busy)return;\n   if(action===\"new\"&&!confirm(\"Issue \"+label+\" for NGN \"+amount+\" to \"+data.units.find((u:any)=>u.id===unitId)?.name+\" due \"+date+\"?\"))return;\n   wait(true);error(\"\");\n   try{\n     const result=await api<any>(\"/me/dues/\"+resident.id+(action&&action!==\"new\"?\"/\"+action+\"/paid\":\"\"),action?{method:\"POST\",body:JSON.stringify(action===\"new\"?{unitId,label,amount,date}:{})}:{});\n     set(result);if(action===\"new\"){describe(\"\");price(\"\");due(\"\");}\n   }catch{error(\"Could not confirm. Refresh before retrying. Check the unit, amount and duplicate entries.\");}\n   finally{wait(false);}\n }\n return <div className=\"mt-2 space-y-2\">\n <button className=\"text-blue-700 underline\" disabled={busy} onClick={()=>run()}>{busy?\"Loading\u2026\":data?\"Refresh dues\":\"Manage dues\"}</button>\n {err&&<p role=\"alert\">{err}</p>}\n {data&&<div className=\"space-y-2 min-w-64\">\n <button onClick={()=>set(undefined)} disabled={busy}>Close ledger</button>\n {!data.units.length?<p>No linked unit.</p>:<form className=\"grid gap-2\" onSubmit={e=>{e.preventDefault();void run(\"new\")}}>\n <select required value={unitId} onChange={e=>pick(e.target.value)}><option value=\"\">Choose unit</option>{data.units.map((u:any)=><option key={u.id} value={u.id}>{u.name}</option>)}</select>\n <input required minLength={2} maxLength={90} placeholder=\"Charge description\" value={label} onChange={e=>describe(e.target.value)}/>\n <input required type=\"number\" min=\"0.01\" max=\"999999999.99\" step=\"0.01\" placeholder=\"Amount (NGN)\" value={amount} onChange={e=>price(e.target.value)}/>\n <label>Due date <input required type=\"date\" value={date} onChange={e=>due(e.target.value)}/></label>\n <button disabled={busy} className=\"bg-navy text-white rounded p-2\">Issue unit charge</button></form>}\n {data.rows.map((x:any)=><div className=\"border-t py-2\" key={x.id}>\n <p>{x.unit} \u00b7 {x.label} \u00b7 NGN {x.amount} \u00b7 Due {x.due} \u00b7 {x.status}</p>\n {x.receipt&&<p>Receipt: {x.receipt.reference}</p>}\n {[\"UNPAID\",\"OVERDUE\"].includes(x.status)&&<button disabled={busy} className=\"text-blue-700 underline\" onClick={()=>{if(confirm(\"Have you verified full payment from \"+resident.name+\" for \"+x.unit+\" / \"+x.label+\" (NGN \"+x.amount+\")? This records payment and issues a receipt.\"))void run(x.id);}}>Record verified full payment</button>}\n </div>)}</div>}</div>\n}\n\nfunction Household({person}:{person:any}){\n const [units,list]=useState<any[]>([]),[links,set]=useState<any[]>(),[id,pick]=useState(\"\"),[relation,rel]=useState(\"\");\n const [busy,wait]=useState(false),[msg,note]=useState(\"\");\n const label=(u:any)=>[u.block,u.label].filter(Boolean).join(\" \");\n async function load(){\n   wait(true);note(\"\");\n   try{const [us,hs]=await Promise.all([api<any[]>(\"/units\"),api<any[]>(\"/households\")]);\n     list(us);set(hs.filter(h=>h.userId===person.id));}\n   catch{note(\"Could not load household links.\");}finally{wait(false);}\n }\n async function change(h?:any){\n   const unit=h?.unit??units.find(u=>u.id===id);\n   if(!unit)return;\n   const enabled=h?.permissions?.createPass===false;\n   if(!confirm((h?(enabled?\"Allow visitor passes\":\"Disable future visitor passes\"):\"Link household with visitor passes disabled\")+\" for \"+person.name+\" (\"+person.phoneE164+\") at \"+label(unit)+\"?\"))return;\n   wait(true);note(\"\");\n   try{await api(h?\"/households/\"+h.id:\"/households\",{method:h?\"PATCH\":\"POST\",body:JSON.stringify(h?{permissions:{createPass:enabled}}:{userId:person.id,unitId:id,relationship:relation.trim(),permissions:{createPass:false,manageMembers:false,approveWalkin:false,raiseAlarm:true}})});\n     pick(\"\");rel(\"\");await load();}\n   catch{note(\"Change not confirmed. Refresh before retrying.\");}finally{wait(false);}\n }\n return <div className=\"mt-2\"><button disabled={busy} className=\"underline text-blue-700\" onClick={load}>{links?\"Refresh household\":\"Manage household\"}</button>\n {msg&&<p role=\"alert\">{msg}</p>}\n {links&&<div className=\"grid gap-2\">\n <button disabled={busy} onClick={()=>set(undefined)}>Close household</button>\n {links.map(h=><div key={h.id}><p>{label(h.unit)} \u00b7 {h.relationship}</p>\n <button className=\"underline\" disabled={busy} onClick={()=>change(h)}>{h.permissions?.createPass===false?\"Enable visitor passes\":\"Disable future visitor passes\"}</button></div>)}\n <select aria-label=\"Link unit\" value={id} disabled={busy} onChange={e=>pick(e.target.value)}><option value=\"\">Select another unit</option>\n {units.filter(u=>!links.some(h=>h.unitId===u.id)).map(u=><option key={u.id} value={u.id}>{label(u)}</option>)}</select>\n <input placeholder=\"Relationship, e.g. tenant\" maxLength={40} value={relation} onChange={e=>rel(e.target.value)}/>\n <button className=\"bg-navy text-white p-2\" disabled={busy||!id||!relation.trim()} onClick={()=>change()}>Link unit</button></div>}</div>\n}\n\nfunction PollPanel(){\n const [q,ask]=useState(\"\"),[options,edit]=useState(\"Yes\\nNo\"),[hours,duration]=useState(\"24\");\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n async function load(publish=false){\n   const choices=options.split(\"\\n\").map(x=>x.trim()).filter(Boolean);\n   if(publish&&(choices.length<2||choices.length>6||choices.some(x=>x.length>80)||new Set(choices.map(x=>x.toLowerCase())).size!==choices.length)){note(\"Use 2\u20136 distinct choices, each up to 80 characters.\");return;}\n   if(publish&&!confirm(\"Publish to all resident and household accounts for \"+hours+\" hours?\"))return;\n   wait(true);note(\"\");\n   try{set(await api<any[]>(\"/me/polls\",publish?{method:\"POST\",body:JSON.stringify({question:q.trim(),choices,hours:Number(hours)})}:{}));if(publish){ask(\"\");note(\"Published.\");}}\n   catch{note(\"Could not confirm. Refresh before trying again.\");}finally{wait(false);}\n }\n return <details className=\"mb-4 rounded border p-4\" onToggle={e=>{if(e.currentTarget.open)void load();}}>\n <summary className=\"cursor-pointer font-bold\">Estate polls</summary>\n <form className=\"grid gap-2 my-3\" onSubmit={e=>{e.preventDefault();void load(true)}}>\n <input required minLength={5} maxLength={180} placeholder=\"Question for residents\" value={q} onChange={e=>ask(e.target.value)}/>\n <label>One option per line (2\u20136)<textarea className=\"block w-full border\" value={options} onChange={e=>edit(e.target.value)}/></label>\n <label>Voting hours <input required type=\"number\" min={1} max={720} value={hours} onChange={e=>duration(e.target.value)}/></label>\n <button className=\"bg-navy text-white rounded p-2\" disabled={busy}>Publish poll</button></form>\n <button disabled={busy} onClick={()=>load()}>Refresh results</button><p>{msg}</p>\n {rows.map(p=><div key={p.id} className=\"border-t py-3\"><strong>{p.question}</strong>\n <p>{p.closed?\"Closed\":\"Results available after\"} \u00b7 {new Date(p.closes).toLocaleString()}</p>\n {p.choices.map((x:string,i:number)=><p key={i}>{x}{p.closed?\" \u00b7 \"+p.totals[i]+\" votes\":\"\"}</p>)}</div>)}</details>\n}\n\nfunction Facilities(){\n const [data,set]=useState<any>(),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n const [name,edit]=useState(\"\"),[opens,start]=useState(\"8\"),[shuts,end]=useState(\"18\");\n async function run(mode=\"\",id=\"\"){\n  if(mode===\"add\"&&Number(opens)>=Number(shuts)){note(\"Closing must be later than opening.\");return;}\n  if(mode===\"cancel\"&&!confirm(\"Cancel this reservation?\"))return;\n  wait(true);note(\"\");\n  try{set(await api<any>(\"/me/facilities\"+(id?\"/\"+id+\"/cancel\":\"\"),mode?{method:\"POST\",body:JSON.stringify(id?{}:{name,opens:Number(opens),shuts:Number(shuts)})}:{}));if(mode===\"add\")edit(\"\");}\n  catch{note(\"Could not confirm. Refresh the schedule before retrying.\");}finally{wait(false);}\n }\n return <details className=\"border rounded mb-4 p-4\" onToggle={e=>{if(e.currentTarget.open)void run();}}>\n <summary className=\"cursor-pointer font-bold\">Facility reservations \u00b7 Abuja time</summary>\n <form className=\"flex flex-wrap gap-3 py-3\" onSubmit={e=>{e.preventDefault();void run(\"add\")}}>\n <input required minLength={2} maxLength={70} placeholder=\"Facility name\" value={name} onChange={e=>edit(e.target.value)}/>\n <label>Opens <input required type=\"number\" min={0} max={23} value={opens} onChange={e=>start(e.target.value)}/></label>\n <label>Closes <input required type=\"number\" min={1} max={24} value={shuts} onChange={e=>end(e.target.value)}/></label>\n <button disabled={busy} className=\"bg-navy text-white rounded p-2\">Add facility</button></form>\n <button disabled={busy} onClick={()=>run()}>Refresh reservations</button><p>{msg}</p>\n {data?.spaces.map((f:any)=><div key={f.id} className=\"py-2 border-t\"><strong>{f.name} \u00b7 {f.opens}:00 to {f.shuts}:00 daily</strong>\n {data.slots.filter((x:any)=>x.space===f.id).map((x:any)=><p key={x.ticket}>{new Date(x.starts).toLocaleString(\"en-GB\",{timeZone:\"Africa/Lagos\"})} \u00b7 1 hour\n {Date.parse(x.starts)>Date.parse(data.now)&&<button className=\"ml-4 underline\" disabled={busy} onClick={()=>run(\"cancel\",x.ticket)}>Cancel reservation</button>}</p>)}</div>)}</details>\n}\n\nfunction MarketReview(){\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n async function run(id=\"\"){\n   if(id&&!confirm(\"Remove this listing from the estate marketplace?\"))return;\n   wait(true);note(\"\");\n   try{const data=await api<any[]>(\"/me/market\"+(id?\"/\"+id:\"\"),id?{method:\"POST\",body:JSON.stringify({state:\"REMOVED\"})}:{});set(data);if(!data.length)note(\"No active listings.\");}\n   catch{note(\"Could not confirm. Refresh listings.\");}finally{wait(false);}\n }\n return <details className=\"border rounded mb-4 p-4\" onToggle={e=>{if(e.currentTarget.open)void run();}}>\n <summary className=\"cursor-pointer font-bold\">Marketplace moderation</summary>\n <button disabled={busy} onClick={()=>run()}>Refresh listings</button><p>{msg}</p>\n {rows.map(x=><div key={x.id} className=\"py-2 border-t break-words\"><strong>{x.title} \u00b7 NGN {x.naira}</strong><p>{x.details}</p>\n <button disabled={busy} className=\"underline text-red-800\" onClick={()=>run(x.id)}>Remove listing</button></div>)}</details>\n}\n\nfunction EstateDesk(){\n const [rows,set]=useState<any[]>([]),[kind,K]=useState(\"UTILITY\"),[title,T]=useState(\"\"),[details,D]=useState(\"\"),[day,Y]=useState(\"\"),[phone,P]=useState(\"\"),[busy,B]=useState(false),[msg,M]=useState(\"\");\n async function load(body?:any){\n  if(busy)return;\n  if(body&&!confirm(body.id?\"Confirm: \"+body.state+\"?\":kind===\"PRO\"?\"Have you verified this provider and obtained permission to publish this number?\":\"Publish and notify residents?\"))return;\n  B(true);M(\"\");\n  try{const data=await api<any[]>(\"/me/desk\"+(body?.id?\"/decision\":\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{});set(data);M(body?\"Saved.\":data.length+\" records\");if(body&&!body.id){T(\"\");D(\"\");P(\"\");Y(\"\");}}\n  catch(e){M(errorMessage(e));set([]);}finally{B(false);}\n }\n const btn=\"rounded border px-3 py-2 mr-2 my-1 disabled:opacity-50\";\n return <details className=\"border-t py-3\" onToggle={e=>{if(e.currentTarget.open)load();}}>\n <summary className=\"font-bold cursor-pointer\">Utilities, moving clearance, lost property & directory</summary>\n <div className=\"grid gap-2 my-3\">\n <select className={btn} value={kind} onChange={e=>{K(e.target.value);T(\"\");D(\"\");}}><option value=\"UTILITY\">Utility schedule</option><option value=\"PRO\">Verified business</option></select>\n <input className={btn} placeholder={kind===\"PRO\"?\"Business name and trade\":\"Water, generator, electricity or maintenance\"} value={title} onChange={e=>T(e.target.value)}/>\n <textarea className={btn} placeholder={kind===\"PRO\"?\"Services and opening hours\":\"Hours (WAT), affected areas and instructions\"} value={details} onChange={e=>D(e.target.value)}/>\n {kind===\"PRO\"?<input className={btn} placeholder=\"Public phone number, no spaces\" value={phone} onChange={e=>P(e.target.value)}/>:<input className={btn} type=\"date\" value={day} onChange={e=>Y(e.target.value)}/>}\n <div><button disabled={busy} className={btn} onClick={()=>load({kind,title,details,day,phone})}>Publish</button><button disabled={busy} className={btn} onClick={()=>load()}>Refresh</button>{busy?\"Loading\u2026\":msg}</div></div>\n <p>Verify ownership privately before handing over lost items. Check the resident\u2019s unit and inventory before approving a move.</p>\n {rows.map(r=><article key={r.id} className=\"border-t py-3 break-words\"><strong>{r.kind} \u00b7 {r.title} \u00b7 {r.state}</strong><p>{r.author} {r.day} {r.phone}</p><p>{r.details}</p>\n {(r.state===\"PENDING\"?[\"APPROVED\",\"DECLINED\"]:r.state===\"DECLINED\"?[]:[\"CLOSED\"]).map(state=><button className={btn} disabled={busy} key={state} onClick={()=>load({id:r.id,state})}>{state===\"CLOSED\"?\"Close / withdraw\":state===\"APPROVED\"?\"Approve\":\"Decline\"}</button>)}</article>)}\n </details>\n}\n"
      ]
    ]
  ],
  "api/src/resident-operations/service-requests.controller.ts": [
    "fb66008f8beb8c1bd7d1a168a1f0ab0b00ac291537461dcb1829d22af824b378",
    [
      [
        3,
        1,
        "import { IsBoolean, IsEnum, IsOptional, IsString, Length } from \"class-validator\";\n"
      ],
      [
        12,
        0,
        "  @IsOptional() @IsBoolean() maintenance?: boolean;\n"
      ]
    ]
  ],
  "api/src/resident-operations/service-requests.service.ts": [
    "f3eb1f466b08c0630a1220085be6c9e49f917b979d4686032d8f060195883740",
    [
      [
        0,
        0,
        "import {randomUUID} from \"node:crypto\";\n"
      ],
      [
        52,
        1,
        "          ...row, maintenance: _sourceKey?.startsWith(\"repair:\") ?? false, status: requestStatus({ ...row, assignedToId }),\n"
      ],
      [
        70,
        1,
        "        const request = await tx.serviceRequest.create({ data: dto.maintenance ? {...data,sourceKey:\"repair:\"+randomUUID()} : data, select });\n"
      ],
      [
        115,
        0,
        "      const followup = !!row.firstResponseAt && !!row.sourceKey?.startsWith(\"repair:\");\n"
      ],
      [
        116,
        2,
        "        where: { id, estateId, assignedToId: user.userId, firstResponseAt: followup ? row.firstResponseAt : null, closedAt: null, adminResponse:row.adminResponse },\n        data: { adminResponse: message, firstResponseAt: row.firstResponseAt ?? new Date() },\n"
      ],
      [
        120,
        1,
        "      await this.change(tx, user, estateId, id, followup ? \"REPAIR_PROGRESS_UPDATED\" : \"SERVICE_REQUEST_REPLIED\");\n"
      ]
    ]
  ],
  "admin/app/service-requests/page.tsx": [
    "f0b3631c5527d247e9ee43b15d89c3cfd1ed48dd65d820a324da47c2a9e5b46c",
    [
      [
        9,
        1,
        "  maintenance?:boolean; id: string; category: string; description: string; preferredTime: string | null;\n"
      ],
      [
        77,
        0,
        "            {row.maintenance&&<strong>Estate maintenance \u00b7 {row.status===\"CLOSED\"?\"Closed\":row.adminResponse?\"Awaiting resident confirmation\":row.assigned?\"Assigned\":\"Awaiting assignment\"}</strong>}\n"
      ],
      [
        95,
        0,
        "            {row.maintenance&&row.assignedToMe&&row.adminResponse&&row.status!==\"CLOSED\"&&<form onSubmit={e=>{e.preventDefault();void act(row.id,\"reply\")}}>\n              <label>Update resident (replaces the previous message)\n              <textarea className=\"block border rounded w-full p-2\" maxLength={1000} value={drafts[row.id]??\"\"} onChange={e=>setDrafts(old=>({...old,[row.id]:e.target.value}))}/></label>\n              <button className=\"bg-navy text-white rounded p-2\" disabled={busy||(drafts[row.id]??\"\").trim().length<3}>Send progress update</button>\n            </form>}\n"
      ]
    ]
  ],
  "mobile-resident/src/screens/ServiceRequestsScreen.tsx": [
    "cccf0fe6a2d41cd6d3f09db10e016340015d953e2e3dcce0f4ac6d866824d9db",
    [
      [
        12,
        1,
        "  maintenance?:boolean; id: string; category: Category; description: string; status: string;\n"
      ],
      [
        18,
        0,
        "  const [repair,setRepair]=useState(false);\n  const [place,setPlace]=useState(\"\");\n  const [kind,setKind]=useState(\"Water\");\n"
      ],
      [
        47,
        1,
        "        body: JSON.stringify({ maintenance:repair, category:repair?(kind===\"Water\"?\"PLUMBING\":kind===\"Electricity\"?\"ELECTRICAL\":\"OTHER\"):category, description:repair?\"[\"+kind+\"] \"+place.trim()+\" \u00b7 \"+description.trim():description.trim(), preferredTime: preferredTime.trim() || undefined }),\n"
      ],
      [
        49,
        1,
        "      setPlace(\"\"); setDescription(\"\"); setPreferredTime(\"\");\n"
      ],
      [
        68,
        1,
        "      <Text style={s.title}>Jobs and maintenance</Text>\n      <View style={s.options}><Button title=\"Service request\" disabled={busy||!repair} onPress={()=>setRepair(false)}/><Button title=\"Estate complaint\" disabled={busy||repair} onPress={()=>setRepair(true)}/></View>\n      {repair?<><Text>Report non-emergency maintenance. First response target: 24 hours. Use Emergency services for immediate danger.</Text>\n      <View style={s.options}>{[\"Water\",\"Electricity\",\"Roads\",\"Waste\",\"Lighting\",\"Other\"].map(k=><Button key={k} title={k} disabled={busy||kind===k} onPress={()=>setKind(k)}/>)}</View>\n      <TextInput style={s.input} placeholder=\"Location or landmark\" accessibilityLabel=\"Location or landmark\" value={place} onChangeText={setPlace} editable={!busy} maxLength={100}/>\n      </>:<>\n"
      ],
      [
        76,
        2,
        "      </>}\n      <TextInput accessibilityLabel=\"Description\" placeholder={repair?\"Describe the problem\":\"Describe the job\"} style={s.input}\n        value={description} onChangeText={setDescription} maxLength={repair?870:1000} multiline editable={!busy} />\n"
      ],
      [
        80,
        1,
        "      <Button title={busy ? \"Working\u2026\" : repair?\"Report issue\":\"Send request\"} disabled={busy || (repair&&(!place.trim()||description.trim().length>870)) || description.trim().length < 5} onPress={() => void submit()} />\n"
      ],
      [
        89,
        1,
        "          <Text style={s.label}>{row.maintenance?\"Estate maintenance\":categories[row.category]} \u00b7 {row.status.replace(/_/g, \" \")}</Text>\n"
      ],
      [
        92,
        3,
        "          {!!row.adminResponse && <Text>Latest update: {row.adminResponse}</Text>}\n          {row.status !== \"CLOSED\" && <Button title={row.maintenance&&row.adminResponse?\"Confirm resolved\":\"Close request\"} disabled={busy} onPress={() =>\n            Alert.alert(row.maintenance&&row.adminResponse?\"Confirm the repair is complete?\":\"Close this request?\", \"Your estate admin will no longer need to respond.\", [\n"
      ]
    ]
  ],
  "mobile-resident/src/screens/HomeScreen.tsx": [
    "c0e8dc705c3f5e1de2e67a38c213ec7759b9f230f5a3684c6e49b1d0e422ae3f",
    [
      [
        0,
        2,
        "import { useState, useEffect, useRef } from \"react\";\nimport { useWindowDimensions, Linking, AppState, Alert, TextInput, View, Text, TouchableOpacity, StyleSheet, ScrollView } from \"react-native\";\n"
      ],
      [
        3,
        1,
        "import { connectSocket, type VisitPendingEvent } from \"../lib/websocket\";\n"
      ],
      [
        14,
        0,
        "  | { kind: \"desk\" }\n  | { kind: \"register\" }\n  | { kind: \"market\" }\n  | { kind: \"parcels\" }\n"
      ],
      [
        20,
        0,
        "  | { kind: \"spaces\" }\n  | { kind: \"polls\" }\n  | { kind: \"profile\" }\n  | { kind: \"dues\" }\n"
      ],
      [
        24,
        0,
        "const destinations=[\n [\"create-pass\",\"Guest passes\",\"Create, resend or cancel\",\"Gate\"],\n [\"parcels\",\"My parcels\",\"Deliveries and pickup\",\"Gate\"],\n [\"report-issue\",\"Report incident\",\"Security and safety\",\"Gate\"],\n [\"service-requests\",\"Jobs & repairs\",\"Services and complaints\",\"Services\"],\n [\"desk\",\"Estate desk\",\"Utilities, lost & found, moving, business directory\",\"Services\"],\n [\"spaces\",\"Facilities\",\"Reserve a time\",\"Services\"],\n [\"dues\",\"Estate dues\",\"Charges and receipts\",\"Services\"],\n [\"community\",\"Community\",\"Neighbourhood feed\",\"Community\"],\n [\"polls\",\"Estate polls\",\"Vote and view results\",\"Community\"],\n [\"register\",\"Staff & vehicles\",\"Set access hours and review movements\",\"Gate\"],\n [\"market\",\"Marketplace\",\"Buy, sell or give away\",\"Community\"],\n [\"profile\",\"My household\",\"Profile and linked units\",\"Account\"],\n [\"telegram\",\"Telegram\",\"Connect your account\",\"Account\"]\n] as const;\n"
      ],
      [
        25,
        0,
        "  const [tab,switchTab]=useState(\"Home\");\n  const [term,searchFor]=useState(\"\");\n  const {width,fontScale}=useWindowDimensions();\n  const compact=width<360||fontScale>1.25;\n"
      ],
      [
        28,
        0,
        "  const [filter,filterBy]=useState(\"All\");\n  const [expanded,expand]=useState(\"\");\n  const [status,setStatus]=useState(\"Loading notices\u2026\");\n  const [saving,save]=useState(\"\");\n  const version=useRef(0);\n  async function refresh(){\n    const seq=++version.current;\n    try{\n      const rows=await api<any[]>(\"/notices\");\n      if(seq!==version.current)return;\n      setNotices(rows);setStatus(\"\");\n    }catch{if(seq===version.current)setStatus(\"Could not refresh. Notices may be out of date.\");}\n  }\n  async function mark(id:string){\n    save(id);\n    try{\n      await api(\"/notices/\"+encodeURIComponent(id)+\"/read\",{method:\"POST\",body:\"{}\"});\n      setNotices(old=>old.map(n=>n.id===id?{...n,read:true}:n));await refresh();\n    }catch{Alert.alert(\"Read status not confirmed\",\"Refresh and try again.\");}\n    finally{save(\"\");}\n  }\n  const unread=notices.filter(n=>!n.read).length;\n  const visible=notices.filter(n=>filter===\"All\"||(filter===\"Unread\"?!n.read:n.priority===filter.toUpperCase()));\n"
      ],
      [
        32,
        1,
        "    void refresh();\n    const sub=AppState.addEventListener(\"change\",state=>{if(state===\"active\")void refresh();});\n    return ()=>{version.current++;sub.remove();};\n"
      ],
      [
        37,
        0,
        "    let active=true;\n"
      ],
      [
        43,
        2,
        "    }).then(sock=>{\n      if(!active){sock?.disconnect();return;}\n      sock?.on(\"notice:new\",refresh);sock?.on(\"connect\",refresh);\n      cleanup=()=>{sock?.off(\"notice:new\",refresh);sock?.off(\"connect\",refresh);sock?.disconnect();};\n    }).catch(()=>{});\n    return ()=>{active=false;cleanup?.();};\n"
      ],
      [
        47,
        0,
        "  if(screen.kind===\"spaces\")return <Spaces back={()=>setScreen({kind:\"home\"})}/>;\n  if(screen.kind===\"polls\")return <Polls back={()=>setScreen({kind:\"home\"})}/>;\n  if(screen.kind===\"profile\")return <Profile back={()=>setScreen({kind:\"home\"})} update={setMe}/>;\n  if(screen.kind===\"dues\")return <Dues back={()=>setScreen({kind:\"home\"})}/>;\n"
      ],
      [
        57,
        0,
        "  if(screen.kind===\"market\")return <Market phone={me?.phoneE164} back={()=>setScreen({kind:\"home\"})}/>;\n  if(screen.kind===\"desk\")return <EstateDesk back={()=>setScreen({kind:\"home\"})} resident={me?.role===\"RESIDENT\"}/>;\n  if(screen.kind===\"register\")return <GateRegister back={()=>setScreen({kind:\"home\"})}/>;\n  if(screen.kind===\"parcels\")return <Parcels back={()=>setScreen({kind:\"home\"})}/>;\n"
      ],
      [
        64,
        0,
        "  const urgent=notices.find(n=>!n.read&&n.priority===\"EMERGENCY\");\n  const menu=destinations.filter(x=>((x[0]!==\"dues\"&&x[0]!==\"register\")||me?.role===\"RESIDENT\")&&x.slice(1).join(\" \").toLowerCase().includes(term.trim().toLowerCase()));\n  const tile=(x:typeof destinations[number])=><TouchableOpacity key={x[0]} accessibilityRole=\"button\" accessibilityLabel={x[1]} accessibilityHint={x[2]}\n    style={{width:compact?\"100%\":\"48%\",backgroundColor:x[0]===\"create-pass\"?\"#F5B84A\":\"#203E58\",borderRadius:14,padding:14,minHeight:84,justifyContent:\"center\"}}\n    onPress={()=>setScreen({kind:x[0]})}>\n    <Text style={{fontSize:16,fontWeight:\"700\",color:x[0]===\"create-pass\"?\"#102C42\":\"white\"}}>{x[1]}</Text>\n    <Text style={{fontSize:13,marginTop:5,color:x[0]===\"create-pass\"?\"#3D341D\":\"#CCDCE9\"}}>{x[2]}</Text></TouchableOpacity>;\n"
      ],
      [
        66,
        3,
        "      <View style={[s.h,{marginBottom:4}]}>\n        <TouchableOpacity style={{flex:1}} onPress={()=>setScreen({kind:\"profile\"})}><Text style={s.nt}>NEXUS   /   RESIDENT</Text>\n        <Text numberOfLines={1} style={s.hello}>Hi {me?.name ?? \"\u2026\"}</Text></TouchableOpacity>\n        <TouchableOpacity style={{padding:12}} onPress={onLogout}><Text style={s.lo}>Sign out</Text></TouchableOpacity>\n"
      ],
      [
        70,
        2,
        "      <View style={{flexDirection:\"row\",marginVertical:8}}>\n        {[\"Home\",\"Services\",\"Notices\"].map(t=><TouchableOpacity key={t} accessibilityRole=\"tab\" accessibilityState={{selected:tab===t}}\n          style={{flex:1,paddingVertical:12,borderBottomWidth:2,borderColor:t===tab?\"#F5B84A\":\"#34516A\"}} onPress={()=>{switchTab(t);searchFor(\"\");filterBy(\"All\");expand(\"\");}}>\n          <Text style={{textAlign:\"center\",fontWeight:\"700\",color:t===tab?\"#F5B84A\":\"white\"}}>{t}{t===\"Notices\"&&unread?\" (\"+unread+\")\":\"\"}</Text></TouchableOpacity>)}\n      </View>\n      <ScrollView key={tab} style={{flex:1}} keyboardShouldPersistTaps=\"handled\" contentContainerStyle={{paddingBottom:24}}>\n"
      ],
      [
        77,
        3,
        "        {urgent&&tab!==\"Notices\"&&<TouchableOpacity style={[s.alert,{backgroundColor:\"#842338\"}]} onPress={()=>{switchTab(\"Notices\");filterBy(\"Emergency\");expand(urgent.id);}}>\n          <Text style={s.actionT}>Emergency notice \u00b7 {urgent.title}</Text></TouchableOpacity>}\n        {tab===\"Home\"&&<>\n          <Text style={s.sec}>Quick actions</Text>\n          <View style={s.grid}>{destinations.slice(0,4).map(tile)}</View>\n          <TouchableOpacity style={[s.actionBtn,{marginVertical:14}]} onPress={()=>switchTab(\"Services\")}><Text style={s.nt}>Browse all services \u2192</Text></TouchableOpacity>\n          <Text style={s.sec}>Latest announcement</Text>\n          {status?<Text style={s.nb}>{status}</Text>:notices.length?<TouchableOpacity style={s.notice} onPress={()=>{switchTab(\"Notices\");filterBy(\"All\");expand(notices[0].id);}}>\n            <Text style={s.nt}>{notices[0].title}</Text><Text numberOfLines={2} style={s.nb}>{notices[0].body}</Text></TouchableOpacity>:<Text style={s.nb}>No announcements yet.</Text>}\n        </>}\n        {tab===\"Services\"&&<>\n          <TextInput accessibilityLabel=\"Search services\" placeholder=\"Search services\" value={term} onChangeText={searchFor} style={{backgroundColor:\"white\",borderRadius:12,padding:12,marginBottom:14}}/>\n          {[\"Gate\",\"Services\",\"Community\",\"Account\"].map(group=>{\n            const cards=menu.filter(x=>x[3]===group);\n            return cards.length?<View key={group} style={{marginBottom:18}}><Text style={s.sec}>{group}</Text><View style={s.grid}>{cards.map(tile)}</View></View>:null;\n          })}\n          {!menu.length&&<Text style={s.nb}>No matching services. Try another word.</Text>}\n        </>}\n        {tab===\"Notices\"&&<>\n        <Text style={s.sec}>Estate announcements \u00b7 {unread} unread</Text>\n        <View style={{flexDirection:\"row\",flexWrap:\"wrap\"}}>\n          {[\"All\",\"Unread\",\"Important\",\"Emergency\"].map(f=><TouchableOpacity key={f} style={{padding:10}} onPress={()=>{filterBy(f);expand(\"\");}}>\n            <Text style={{color:filter===f?\"#F5A623\":\"white\"}}>{f}</Text>\n          </TouchableOpacity>)}\n          <TouchableOpacity onPress={refresh} style={{padding:10}}><Text style={s.nt}>Refresh</Text></TouchableOpacity>\n        </View>\n        {!!status&&<Text style={s.muted}>{status}</Text>}\n        {!status&&!visible.length&&<Text style={s.muted}>No matching announcements.</Text>}\n        {visible.map(n=><View key={n.id} style={s.notice}>\n          <TouchableOpacity accessibilityRole=\"button\" accessibilityState={{expanded:expanded===n.id}} onPress={()=>expand(expanded===n.id?\"\":n.id)}>\n            <Text style={{color:n.priority===\"EMERGENCY\"?\"#ffaaa1\":\"#cbd5e1\"}}>{n.read?\"\":\"Unread \u00b7 \"}{n.priority} \u00b7 {new Date(n.sentAt).toLocaleString()}</Text>\n            <Text style={s.nt}>{n.title}</Text>\n            <Text style={s.nb} numberOfLines={expanded===n.id?undefined:3}>{n.body}</Text>\n            <Text style={[s.nt,{paddingVertical:10}]}>{expanded===n.id?\"Collapse\":\"Read full notice\"}</Text>\n"
      ],
      [
        81,
        21,
        "          {expanded===n.id&&!n.read&&<TouchableOpacity disabled={!!saving} style={s.actionBtn} onPress={()=>mark(n.id)}>\n            <Text style={s.actionT}>{saving===n.id?\"Saving\u2026\":\"Mark as read\"}</Text>\n          </TouchableOpacity>}\n        </View>)}\n        </>}\n"
      ],
      [
        104,
        0,
        "        <TouchableOpacity accessibilityRole=\"button\" style={[s.actionBtn,{flex:1,justifyContent:\"center\"}]} onPress={()=>setScreen({kind:\"emergency\"})}><Text style={[s.actionT,{textAlign:\"center\"}]}>Emergency services</Text></TouchableOpacity>\n"
      ],
      [
        127,
        3,
        "  grid:{flexDirection:\"row\",flexWrap:\"wrap\",justifyContent:\"space-between\",rowGap:10},\n  panicWrap: { flexDirection:\"row\",gap:10,paddingTop:10,paddingBottom:24 },\n  panic: {flex:1,justifyContent:\"center\", backgroundColor: \"#B71D33\", paddingVertical: 16, borderRadius: 100, alignItems: \"center\" },\n  panicT: { color: \"#fff\", fontSize: 20, fontWeight: \"900\", letterSpacing: 1 }\n"
      ],
      [
        131,
        0,
        "\nfunction Dues({back}:{back:()=>void}){\n const [rows,set]=useState<any[]>([]),[state,status]=useState(\"Loading\u2026\");\n async function load(){\n   status(\"Loading\u2026\");\n   try{const res=await api<{rows:any[]}>(\"/me/dues\");set(res.rows);status(res.rows.length?\"\":\"No charges yet.\");}\n   catch{set([]);status(\"Unable to load dues. Try Refresh.\");}\n }\n useEffect(()=>{void load();},[]);\n return <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n <TouchableOpacity onPress={back} style={s.actions}><Text style={s.nt}>\u2190 Back</Text></TouchableOpacity>\n <Text style={s.hello}>Estate dues</Text>\n <Text style={s.nb}>Unit charges in Nigerian naira. Pay through your estate\u2019s usual channel. Receipts appear here after management records your full payment.</Text>\n <TouchableOpacity disabled={state===\"Loading\u2026\"} onPress={load} style={[s.actionBtn,s.actions]}><Text style={s.actionT}>Refresh</Text></TouchableOpacity>\n {!!state&&<Text style={s.nb}>{state}</Text>}\n {rows.map(x=><View key={x.id} style={s.notice}>\n <Text style={s.nt}>{x.unit} \u00b7 {x.status}</Text>\n <Text style={s.actionT}>{x.label} \u00b7 NGN {x.amount}</Text><Text style={s.nb}>Due {x.due}</Text>\n {x.receipt&&<Text selectable style={s.nb}>Payment receipt \u00b7 NGN {x.amount}{\"\\n\"}Recorded {new Date(x.receipt.recorded).toLocaleString()}{\"\\n\"}{x.receipt.reference}</Text>}\n </View>)}</ScrollView>\n}\n\nfunction Profile({back,update}:{back:()=>void;update:(x:any)=>void}){\n const [user,set]=useState<any>(),[name,input]=useState(\"\"),[busy,wait]=useState(true),[msg,note]=useState(\"\");\n async function load(){\n   wait(true);note(\"\");\n   try{const data=await api<any>(\"/me\");set(data);update(data);input(data.name);}\n   catch{note(\"Profile unavailable. Try again.\");}finally{wait(false);}\n }\n useEffect(()=>{void load();},[]);\n async function save(){\n   wait(true);note(\"\");\n   try{const saved=await api<any>(\"/me\",{method:\"PATCH\",body:JSON.stringify({name:name.trim()})});\n     const next={...user,name:saved.name};set(next);update(next);input(saved.name);note(\"Name saved.\");}\n   catch{note(\"Save not confirmed. Reopen your profile to check.\");}finally{wait(false);}\n }\n return <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n <TouchableOpacity style={s.actions} onPress={back}><Text style={s.nt}>\u2190 Back</Text></TouchableOpacity>\n <Text style={s.hello}>My profile</Text>\n {user?<><Text style={s.nb}>Name</Text>\n <TextInput accessibilityLabel=\"Name\" style={{backgroundColor:\"white\",borderRadius:8,padding:12,marginVertical:10}} value={name} maxLength={120} onChangeText={input} editable={!busy}/>\n <Text style={s.nb}>{user.phoneE164} \u00b7 {user.role.replace(/_/g,\" \")}</Text>\n <TouchableOpacity style={s.actionBtn} disabled={busy||!name.trim()||name.trim()===user.name} onPress={save}><Text style={s.actionT}>Save name</Text></TouchableOpacity>\n <Text style={s.sec}>My household links</Text>\n {!user.household.length&&<Text style={s.nb}>No linked unit.</Text>}\n {user.household.map((h:any)=><View key={h.id} style={s.notice}><Text style={s.nt}>{[h.unit.block,h.unit.label].filter(Boolean).join(\" \")} \u00b7 {h.relationship}</Text>\n <Text style={s.nb}>Visitor passes: {h.permissions?.createPass===false?\"Disabled\":\"Allowed\"}</Text></View>)}\n <Text style={s.nb}>Ask your estate admin to change your registered number, unit or permissions.</Text></>:!busy&&<TouchableOpacity onPress={load}><Text style={s.nt}>Retry</Text></TouchableOpacity>}\n <Text accessibilityLiveRegion=\"polite\" style={s.nt}>{busy?\"Please wait\u2026\":msg}</Text></ScrollView>\n}\n\nfunction Polls({back}:{back:()=>void}){\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n async function load(id?:string,choice?:number){\n   wait(true);note(\"\");\n   try{\n     const data=await api<any[]>(id?\"/me/polls/\"+id+\"/vote\":\"/me/polls\",id?{method:\"POST\",body:JSON.stringify({choice})}:{});\n     set(data);note(id?\"Vote recorded.\":data.length?\"\":\"No polls yet.\");\n   }catch{note(id?\"Vote not confirmed. Refresh to check if the poll closed or your vote was already recorded.\":\"Could not load polls. Tap Refresh.\");}\n   finally{wait(false);}\n }\n useEffect(()=>{void load();},[]);\n return <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n <TouchableOpacity onPress={back} style={s.actions}><Text style={s.nt}>\u2190 Back</Text></TouchableOpacity>\n <Text style={s.hello}>Estate polls</Text>\n <Text style={s.nb}>One final vote per account. Your choice is stored with your account. Only totals are shown to others after closing.</Text>\n <TouchableOpacity disabled={busy} onPress={()=>load()} style={s.actionBtn}><Text style={s.actionT}>{busy?\"Updating\u2026\":\"Refresh\"}</Text></TouchableOpacity>\n <Text accessibilityLiveRegion=\"polite\" style={s.nt}>{msg}</Text>\n {rows.map(p=><View key={p.id} style={s.notice}><Text style={s.actionT}>{p.question}</Text>\n <Text style={s.nb}>{p.closed?\"Closed\":\"Closes\"} \u00b7 {new Date(p.closes).toLocaleString()}</Text>\n {p.choices.map((x:string,i:number)=><TouchableOpacity key={i} style={[s.actionBtn,{marginTop:8}]} disabled={busy||p.closed||p.mine!=null}\n onPress={()=>Alert.alert(\"Confirm final vote\",p.question+\"\\n\"+x,[{text:\"Cancel\",style:\"cancel\"},{text:\"Vote\",onPress:()=>void load(p.id,i)}])}>\n <Text style={s.nt}>{x}{p.mine===i?\" \u00b7 Your vote\":\"\"}{p.closed?\" \u00b7 \"+p.totals[i]+\" votes\":\"\"}</Text></TouchableOpacity>)}</View>)}</ScrollView>\n}\n\nfunction Spaces({back}:{back:()=>void}){\n const [data,set]=useState<any>(),[busy,wait]=useState(false),[msg,note]=useState(\"\"),[space,pick]=useState(\"\"),[day,select]=useState(\"\");\n async function run(path=\"\",body={}){\n   wait(true);note(\"\");\n   try{set(await api<any>(\"/me/facilities\"+path,path?{method:\"POST\",body:JSON.stringify(body)}:{}));note(path===\"/book\"?\"Reservation confirmed.\":path?\"Reservation cancelled.\":\"\");}\n   catch{note(\"Not confirmed. Refresh to check availability and your bookings.\");}finally{wait(false);}\n }\n useEffect(()=>{void run();},[]);\n const hour=3600000,now=Date.parse(data?.now);\n const wat=(t:number)=>new Date(t+hour).toISOString().slice(0,16).replace(\"T\",\" \");\n const f=data?.spaces.find((x:any)=>x.id===space)??data?.spaces[0];\n const times=f?Array.from({length:168},(_,i)=>(Math.floor(now/hour)+i+1)*hour).filter(t=>t<now+168*hour&&new Date(t+hour).getUTCHours()>=f.opens&&new Date(t+hour).getUTCHours()<f.shuts):[];\n const days=Array.from(new Set(times.map(t=>wat(t).slice(0,10))));\n const chosen=days.includes(day)?day:days[0];\n return <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n <TouchableOpacity style={s.actions} onPress={back}><Text style={s.nt}>\u2190 Back</Text></TouchableOpacity>\n <Text style={s.hello}>Facility bookings</Text><Text style={s.nb}>One hour per reservation \u00b7 Next 7 days \u00b7 Abuja time</Text>\n <TouchableOpacity disabled={busy} style={s.actionBtn} onPress={()=>run()}><Text style={s.actionT}>{busy?\"Updating\u2026\":\"Refresh schedule\"}</Text></TouchableOpacity>\n <Text accessibilityLiveRegion=\"polite\" style={s.nt}>{msg}</Text>\n {data&&<><Text style={s.sec}>My bookings</Text>\n {!data.slots.some((x:any)=>x.ticket)&&<Text style={s.nb}>No current bookings.</Text>}\n {data.slots.filter((x:any)=>x.ticket).map((x:any)=><View style={s.notice} key={x.ticket}>\n <Text style={s.actionT}>{data.spaces.find((y:any)=>y.id===x.space)?.name} \u00b7 {wat(Date.parse(x.starts))}</Text>\n {Date.parse(x.starts)>now&&<TouchableOpacity disabled={busy} onPress={()=>Alert.alert(\"Cancel booking?\",wat(Date.parse(x.starts)),[{text:\"Keep\"},{text:\"Cancel booking\",onPress:()=>void run(\"/\"+x.ticket+\"/cancel\")}])}><Text style={[s.nt,{padding:12}]}>Cancel booking</Text></TouchableOpacity>}</View>)}\n <Text style={s.sec}>{f?\"Choose a facility\":\"No facilities listed yet.\"}</Text>\n {data.spaces.map((x:any)=><TouchableOpacity style={s.actionBtn} key={x.id} onPress={()=>{pick(x.id);select(\"\");}}><Text style={s.nt}>{x.id===f.id?\"\u2713 \":\"\"}{x.name}</Text></TouchableOpacity>)}\n <ScrollView horizontal>{days.map(d=><TouchableOpacity key={d} style={{padding:14}} onPress={()=>select(d)}><Text style={d===chosen?s.nt:s.nb}>{d.slice(5)}</Text></TouchableOpacity>)}</ScrollView>\n {times.filter(t=>wat(t).startsWith(chosen)).map(t=>{\n const taken=data.slots.some((x:any)=>x.space===f.id&&Date.parse(x.starts)===t);\n return <TouchableOpacity key={t} disabled={busy||taken} style={s.notice} onPress={()=>Alert.alert(\"Reserve for one hour?\",f.name+\" \u00b7 \"+wat(t)+\" WAT\",[{text:\"Back\"},{text:\"Book\",onPress:()=>void run(\"/book\",{space:f.id,starts:new Date(t).toISOString()})}])}><Text style={taken?s.nb:s.nt}>{wat(t).slice(11)} \u00b7 {taken?\"Booked\":\"Available\"}</Text></TouchableOpacity>\n })}</>}</ScrollView>\n}\n\nfunction Parcels({back}:{back:()=>void}){\n const guard=false;\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n const [phone,number]=useState(\"\"),[courier,company]=useState(\"\"),[tracking,ref]=useState(\"\"),[search,find]=useState(\"\");\n const field={backgroundColor:\"white\",padding:12,borderRadius:8};\n async function run(path=\"\",body?:object){\n  wait(true);note(\"\");\n  try{\n    const result=await api<any[]>(\"/me/parcels\"+path,body?{method:\"POST\",body:JSON.stringify(body)}:{});\n    set(result);\n    if(body){note(path?\"Status updated.\":\"Parcel logged.\");find(\"\");number(\"\");company(\"\");ref(\"\");}\n  }catch{note(\"Unable to confirm. Refresh first, then check the registered number, courier and unique reference.\");}\n  finally{wait(false);}\n }\n useEffect(()=>{void run();},[]);\n function log(){\n  let n=phone.replace(/[ ()-]/g,\"\");\n  if(/^0[789][0-9]{9}$/.test(n))n=\"+234\"+n.slice(1);\n  if(!/^[+][1-9][0-9]{7,14}$/.test(n)||courier.trim().length<2||!/^[-a-zA-Z0-9._/]{3,64}$/.test(tracking.trim()))return Alert.alert(\"Check details\",\"Use the registered mobile number, courier name and a reference of 3\u201364 letters, digits or . _ / -\");\n  const draft={phone:n,courier:courier.trim(),tracking:tracking.trim()};\n  Alert.alert(\"Check delivery details\",draft.courier+\" \u00b7 \"+draft.tracking+\" \u00b7 \"+n,[{text:\"Edit\"},{text:\"Log parcel\",onPress:()=>void run(\"\",draft)}]);\n }\n const visible=rows.filter(x=>[x.recipient,x.tracking,x.courier].join(\" \").toLowerCase().includes(search.trim().toLowerCase()));\n return <ScrollView style={{backgroundColor:\"#eef3f7\"}} contentContainerStyle={{padding:20,paddingTop:56,paddingBottom:110,gap:12}}>\n <TouchableOpacity onPress={back}><Text style={{paddingVertical:10}}>\u2190 Back</Text></TouchableOpacity>\n <Text style={{fontSize:24,fontWeight:\"700\"}}>{guard?\"Parcel desk\":\"My parcels\"}</Text>\n {guard&&<><Text>Log an arrival using the recipient\u2019s registered number. Do not enter a pickup PIN.</Text>\n <TextInput style={field} placeholder=\"Registered phone\" keyboardType=\"phone-pad\" value={phone} onChangeText={number} maxLength={24}/>\n <TextInput style={field} placeholder=\"Courier\" value={courier} onChangeText={company} maxLength={60}/>\n <TextInput style={field} placeholder=\"Tracking or desk reference\" value={tracking} onChangeText={ref} maxLength={64}/>\n <TouchableOpacity disabled={busy} onPress={log}><Text style={{padding:12,backgroundColor:\"#fac052\"}}>Log arrival</Text></TouchableOpacity>\n <Text>Awaiting pickup and handovers from the last seven days</Text></>}\n <TouchableOpacity disabled={busy} onPress={()=>run()}><Text style={{padding:12,color:\"white\",backgroundColor:\"#163753\"}}>{busy?\"Updating\u2026\":\"Refresh parcels\"}</Text></TouchableOpacity>\n {!!msg&&<Text accessibilityLiveRegion=\"polite\">{msg}</Text>}\n <TextInput style={field} placeholder=\"Search parcels\" value={search} onChangeText={find}/>\n {!busy&&!msg&&!visible.length&&<Text>No matching parcels.</Text>}\n {visible.map(x=><View key={x.id} style={field}>\n <Text style={{fontWeight:\"700\"}}>{x.courier} \u00b7 {x.tracking}</Text>\n {guard&&<Text>{x.recipient}</Text>}\n <Text>Arrived: {new Date(x.arrived).toLocaleString()}</Text>\n <Text>{x.handed?\"Handed over: \"+new Date(x.handed).toLocaleString():\"Awaiting pickup\"}</Text>\n {!!x.confirmed&&<Text>Receipt confirmed: {new Date(x.confirmed).toLocaleString()}</Text>}\n {(guard?!x.handed:!!x.handed&&!x.confirmed)&&<TouchableOpacity disabled={busy} onPress={()=>Alert.alert(guard?\"Already handed to the verified recipient?\":\"Have you received this parcel?\",x.courier+\" \u00b7 \"+x.tracking,[{text:\"Back\"},{text:\"Confirm\",onPress:()=>void run(\"/\"+x.id+(guard?\"/hand\":\"/confirm\"),{})}])}><Text style={{padding:12,color:\"#145682\"}}>{guard?\"Record handover\":\"Confirm receipt\"}</Text></TouchableOpacity>}\n </View>)}</ScrollView>\n}\n\nfunction Market({phone,back}:{phone?:string;back:()=>void}){\n const [rows,set]=useState<any[]>([]),[busy,wait]=useState(false),[msg,note]=useState(\"\");\n const [title,name]=useState(\"\"),[details,edit]=useState(\"\"),[price,amount]=useState(\"\"),[q,search]=useState(\"\");\n const [mine,own]=useState(false),[draft,open]=useState(false);\n const field={backgroundColor:\"white\",padding:12,borderRadius:8};\n async function run(id=\"\",body?:object){\n   wait(true);note(\"\");\n   try{\n     const data=await api<any[]>(\"/me/market\"+(id?\"/\"+id:\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{});\n     set(data);\n     if(body&&!id){name(\"\");edit(\"\");amount(\"\");open(false);search(\"\");own(true);note(\"Listing published.\");}\n     if(id)note(\"Listing closed.\");\n   }catch{note(\"Could not confirm. Refresh your listings before trying again.\");}\n   finally{wait(false);}\n }\n useEffect(()=>{void run();},[]);\n function publish(){\n   if(!phone||title.trim().length<3||details.trim().length<5||!/^\\d{1,9}$/.test(price))return Alert.alert(\"Check listing\",\"Enter a title, description and whole naira amount. Reopen your profile if your phone is missing.\");\n   Alert.alert(\"Publish to your estate?\",title.trim()+\" \u00b7 NGN \"+price+\"\\nResidents will see your registered number \"+phone+\" and can call you.\",[{text:\"Back\"},{text:\"Publish\",onPress:()=>void run(\"\",{title:title.trim(),details:details.trim(),naira:Number(price),sharePhone:true,expectedPhone:phone})}]);\n }\n const visible=rows.filter(x=>(!mine||x.mine)&&(x.title+\" \"+x.details).toLowerCase().includes(q.trim().toLowerCase()));\n return <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110,gap:12}}>\n <TouchableOpacity onPress={back}><Text style={s.nt}>\u2190 Back</Text></TouchableOpacity>\n <Text style={s.hello}>Resident marketplace</Text>\n <Text style={s.nb}>Only in your estate. Arrange payment and pickup directly with the seller.</Text>\n <TouchableOpacity disabled={busy} style={s.actionBtn} onPress={()=>open(!draft)}><Text style={s.actionT}>{draft?\"Hide draft\":\"+ List an item\"}</Text></TouchableOpacity>\n {draft&&<>\n <TextInput style={field} placeholder=\"Item name\" maxLength={80} value={title} onChangeText={name}/>\n <TextInput style={field} placeholder=\"Description and condition\" multiline maxLength={600} value={details} onChangeText={edit}/>\n <TextInput style={field} placeholder=\"NGN \u00b7 enter 0 for free\" keyboardType=\"number-pad\" maxLength={9} value={price} onChangeText={amount}/>\n <TouchableOpacity disabled={busy} style={s.actionBtn} onPress={publish}><Text style={s.nt}>Review and publish</Text></TouchableOpacity></>}\n <TextInput style={field} placeholder=\"Search listings\" value={q} onChangeText={search}/>\n <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>\n <TouchableOpacity onPress={()=>own(!mine)}><Text style={s.nt}>{mine?\"Show all\":\"My listings\"}</Text></TouchableOpacity>\n <TouchableOpacity disabled={busy} onPress={()=>run()}><Text style={s.nt}>{busy?\"Updating\u2026\":\"Refresh\"}</Text></TouchableOpacity></View>\n <Text accessibilityLiveRegion=\"polite\" style={s.nb}>{msg||(!busy&&!visible.length?\"No matching listings.\":\"\")}</Text>\n {visible.map(x=><View key={x.id} style={s.notice}>\n <Text style={s.actionT}>{x.title} \u00b7 {x.naira?\"NGN \"+x.naira.toLocaleString():\"Free\"}</Text><Text style={s.nb}>{x.details}</Text>\n {x.mine?[\"SOLD\",\"REMOVED\"].map(state=><TouchableOpacity key={state} disabled={busy} style={s.actionBtn} onPress={()=>Alert.alert(state===\"SOLD\"?\"Mark sold?\":\"Remove listing?\",x.title,[{text:\"Cancel\"},{text:\"Confirm\",onPress:()=>void run(x.id,{state})}])}><Text style={s.nt}>{state===\"SOLD\"?\"Mark sold\":\"Remove\"}</Text></TouchableOpacity>):\n x.phone?<TouchableOpacity style={s.actionBtn} onPress={()=>Linking.openURL(\"tel:\"+x.phone).catch(()=>Alert.alert(\"Call manually\",x.phone))}><Text style={s.nt}>Call seller \u00b7 {x.phone}</Text></TouchableOpacity>:<Text style={s.nb}>Contact unavailable</Text>}\n </View>)}</ScrollView>\n}\n\nfunction GateRegister({back}:{back:()=>void}){\n const guard=false, [tab,change]=useState(\"STAFF\"),[data,set]=useState<any>({rows:[]}),[busy,wait]=useState(false),[error,fail]=useState(\"\");\n const [label,L]=useState(\"\"),[detail,D]=useState(\"\"),[start,S]=useState(\"8\"),[end,E]=useState(\"18\"),[days,Y]=useState(\"12345\"),[mins,M]=useState(\"60\"),[q,Q]=useState(\"\");\n const locked=useRef(false);\n async function request(body?:any){\n  if(locked.current)return;locked.current=true;wait(true);fail(\"\");\n  try{const res=await api<any>(\"/me/gate\"+(body?.action?\"/change\":\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{});\n   set(res);if(body&&!body.action){L(\"\");D(\"\");Q(\"\");}\n  }catch(e){fail((e as Error).message);set({rows:[]});}finally{wait(false);locked.current=false;}\n }\n useEffect(()=>{request();const timer=setInterval(()=>request(),60000);return ()=>clearInterval(timer);},[]);\n const note=tab===\"NOTE\",round=tab===\"ROUND\",car=tab===\"CAR\",canAdd=!guard||note||(round&&data.supervisor);\n const button=(name:string,fn:()=>void,selected=true)=><TouchableOpacity key={name} accessibilityRole=\"button\" disabled={busy} onPress={fn} style={{padding:12,margin:3,borderRadius:12,backgroundColor:selected?\"#09594e\":\"#e2eeec\"}}><Text style={{fontWeight:\"700\",color:selected?\"white\":\"#114940\"}}>{name}</Text></TouchableOpacity>;\n const field=(name:string,value:string,setter:(v:string)=>void)=><View style={{marginVertical:5}}><Text style={{color:\"#365b55\"}}>{name}</Text><TextInput accessibilityLabel={name} value={value} onChangeText={setter} style={{borderWidth:1,borderColor:\"#bdd4d0\",color:\"#123832\",backgroundColor:\"white\",padding:11,borderRadius:10}}/></View>;\n const act=(r:any,action:string)=>Alert.alert(action===\"PARK\"?\"Approve parking?\":action===\"UNPARK\"?\"Withdraw parking?\":action===\"IN\"?\"Identity and permission verified?\":action===\"OUT\"?\"Confirm departure\":action===\"ACK\"?\"Accept handover?\":\"Cancel future access?\",r.label,[{text:\"Cancel\"},{text:\"Confirm\",onPress:()=>request({id:r.id,version:r.version,action,scan:\"\"})}]);\n \n const rows=data.rows.filter((r:any)=>r.kind===tab&&(r.label+\" \"+r.detail+\" \"+r.author).toLowerCase().includes(q.trim().toLowerCase()));\n return <ScrollView style={{backgroundColor:\"#f2f7f6\"}} contentContainerStyle={{padding:18,paddingBottom:80}} keyboardShouldPersistTaps=\"handled\">\n <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>{button(\"\u2039 Home\",back,false)}{button(busy?\"Updating\u2026\":\"Refresh\",()=>request(),false)}</View>\n <Text style={{fontSize:26,fontWeight:\"800\",marginVertical:12,color:\"#133834\"}}>{guard?\"Gate register\":\"Staff & vehicles\"}</Text>\n <View style={{flexDirection:\"row\",flexWrap:\"wrap\"}}>{(guard?[[\"STAFF\",\"Staff\"],[\"CAR\",\"Vehicles\"],[\"NOTE\",\"Handover\"],[\"ROUND\",\"Patrols\"]]:[[\"STAFF\",\"Staff\"],[\"CAR\",\"Vehicles\"]]).map(([k,n])=>button(n,()=>{change(k);L(\"\");D(\"\");Q(\"\");},tab===k))}</View>\n {!!error&&<Text style={{color:\"#ad2929\"}}>{error} \u00b7 Refresh before continuing.</Text>}\n {guard&&<Text style={{marginVertical:8}}>Check identity and estate permission separately. Registration alone does not authorise entry.</Text>}\n {guard&&data.rows.some((r:any)=>r.kind===\"ROUND\"&&r.late&&!r.closed)&&<Text style={{color:\"#aa3700\",fontWeight:\"700\"}}>Overdue patrol \u00b7 open Patrols</Text>}\n {field(\"Find a record\",q,Q)}\n {!rows.length&&!error&&!busy&&<Text>No matching records</Text>}\n {rows.map((r:any)=><View key={r.id} style={{padding:15,marginVertical:6,borderRadius:14,backgroundColor:\"white\"}}>\n <Text style={{fontSize:17,fontWeight:\"700\",color:\"#173934\"}}>{r.label} \u00b7 {r.author}</Text><Text>{r.detail}</Text>\n {round?<Text style={{color:r.late&&!r.closed?\"#b12404\":\"#334e48\"}}>{r.closed?(Date.parse(r.changed)>Date.parse(r.due)?\"Completed late\":\"Completed\"):r.late?\"OVERDUE\":\"Due\"} \u00b7 {new Date(r.due).toLocaleString()}</Text>:!note&&<Text>{r.start_hour}:00\u2013{r.end_hour}:00 WAT \u00b7 {r.days.split(\"\").map((x:string)=>[\"\",\"Mon\",\"Tue\",\"Wed\",\"Thu\",\"Fri\",\"Sat\",\"Sun\"][Number(x)]).join(\" \")} \u00b7 {r.inside?\"Inside\":\"Outside\"}</Text>}\n <Text>{r.closed?(note?\"Acknowledged\":round?\"Scanned\":\"Revoked\"):\"Updated\"} \u00b7 {new Date(r.changed).toLocaleString()}</Text>\n {car&&!r.closed&&<Text>{r.parking?\"Parking approved\":\"No parking permission\"}</Text>}\n {car&&data.supervisor&&!r.closed&&button(r.parking?\"Withdraw parking\":\"Approve parking\",()=>act(r,r.parking?\"UNPARK\":\"PARK\"),false)}\n {!guard&&!r.closed&&button(\"Revoke\",()=>act(r,\"REVOKE\"),false)}\n {guard&&!round&&!note&&(!r.closed||r.inside)&&button(r.inside?\"Record exit\":\"Record arrival\",()=>act(r,r.inside?\"OUT\":\"IN\"))}\n {note&&!r.closed&&button(\"Acknowledge handover\",()=>act(r,\"ACK\"))}\n \n </View>)}\n {canAdd&&<View style={{marginTop:18}}><Text style={{fontSize:19,fontWeight:\"700\"}}>{note?\"Leave a shift note\":round?\"Schedule a checkpoint\":car?\"Register a vehicle\":\"Register staff\"}</Text>\n {field(note?\"Subject\":round?\"Checkpoint ID\":car?\"Number plate\":\"Full name\",label,L)}\n {field(note?\"Outstanding work\":round?\"Patrol instructions\":car?\"Vehicle description\":\"Role\",detail,D)}\n {round? <>{field(\"Due in minutes (1\u20131440)\",mins,M)}<Text>Place a QR containing exactly NEXUS:{label.trim()} at the checkpoint. A scan records a check-in, not proof of location.</Text></>:!note&&<>{field(\"Days (1 Monday to 7 Sunday, e.g. 12345)\",days,Y)}{field(\"Start hour WAT (0\u201323)\",start,S)}{field(\"End hour WAT (1\u201324)\",end,E)}</>}\n {button(\"Save\",()=>request({kind:tab,label,detail,start:note||round?0:Number(start),end:note||round?24:Number(end),days:note||round?\"1234567\":days,minutes:round?Number(mins):60}))}</View>}\n </ScrollView>\n}\n\nfunction EstateDesk({back,resident}:{back:()=>void;resident:boolean}){\n const guard=false,[tab,K]=useState(guard?\"MOVE\":\"UTILITY\"),[rows,set]=useState<any[]>([]),[title,T]=useState(\"\"),[details,D]=useState(\"\"),[day,Y]=useState(\"\"),[query,Q]=useState(\"\"),[busy,B]=useState(false),[msg,M]=useState(\"\");\n const lock=useRef(false);\n async function load(body?:any){\n  if(lock.current)return;lock.current=true;B(true);M(\"\");\n  try{set(await api<any[]>(\"/me/desk\"+(body?.id?\"/decision\":\"\"),body?{method:\"POST\",body:JSON.stringify(body)}:{}));if(body){T(\"\");D(\"\");Y(\"\");Q(\"\");M(\"Saved.\");}}\n  catch(e){set([]);M((e as Error).message);}finally{lock.current=false;B(false);}\n }\n useEffect(()=>{load();const sub=AppState.addEventListener(\"change\",state=>{if(state===\"active\")load();});const timer=setInterval(()=>load(),60000);return ()=>{sub.remove();clearInterval(timer);};},[]);\n const btn=(name:string,fn:()=>void,on=true)=><TouchableOpacity key={name} accessibilityRole=\"button\" disabled={busy} onPress={fn} style={{backgroundColor:on?\"#124c49\":\"#dbeae7\",borderRadius:12,padding:12,margin:3}}><Text style={{fontWeight:\"700\",color:on?\"white\":\"#164845\"}}>{name}</Text></TouchableOpacity>;\n const field=(text:string,v:string,fn:(v:string)=>void)=><View style={{marginVertical:6}}><Text>{text}</Text><TextInput accessibilityLabel={text} value={v} onChangeText={fn} style={{backgroundColor:\"white\",borderColor:\"#aac5be\",borderWidth:1,padding:12,borderRadius:10,color:\"#122c32\"}}/></View>;\n const move=tab===\"MOVE\",lost=tab===\"LOST\"||tab===\"FOUND\";\n const filtered=rows.filter(r=>r.kind===tab&&(r.title+\" \"+r.details+\" \"+(r.author||\"\")).toLowerCase().includes(query.trim().toLowerCase()));\n return <ScrollView keyboardShouldPersistTaps=\"handled\" style={{backgroundColor:\"#f3f7f5\"}} contentContainerStyle={{padding:18,paddingBottom:80}}>\n <View style={{flexDirection:\"row\",justifyContent:\"space-between\"}}>{btn(\"\u2039 Home\",back,false)}{btn(\"Refresh\",()=>load(),false)}</View>\n <Text style={{fontSize:25,fontWeight:\"800\",color:\"#12394a\",marginVertical:12}}>{guard?\"Today\u2019s approved moves\":\"Estate desk\"}</Text>\n {guard?<Text>Refresh before release. Check identity, unit and items against the approval. Dates use WAT.</Text>:<View style={{flexDirection:\"row\",flexWrap:\"wrap\"}}>{[[\"UTILITY\",\"Utilities\"],[\"LOST\",\"Lost\"],[\"FOUND\",\"Found\"],[\"PRO\",\"Directory\"],...(resident?[[\"MOVE\",\"Moving\"]]:[])].map(([k,n])=>btn(n,()=>{K(k);Q(\"\");T(\"\");D(\"\");Y(\"\");M(\"\");},tab===k))}</View>}\n {lost&&<Text>Visible to your estate. Keep identifying details private. Contact management to prove ownership and collect an item.</Text>}\n {field(\"Search this list\",query,Q)}\n <Text accessibilityLiveRegion=\"polite\">{busy?\"Updating\u2026\":msg||(!filtered.length?\"No matching records\":\"\")}</Text>\n {filtered.map(r=><View key={r.id} style={{backgroundColor:\"white\",borderRadius:15,padding:16,marginVertical:6}}>\n <Text style={{fontSize:17,fontWeight:\"700\",color:\"#164845\"}}>{r.title}</Text>\n {move&&<Text>{r.author} \u00b7 {r.state}</Text>}{!!r.day&&<Text>{r.day} \u00b7 WAT</Text>}<Text style={{marginVertical:7}}>{r.details}</Text>\n {!!r.phone&&btn(\"Call \"+r.phone,()=>Linking.openURL(\"tel:\"+r.phone).catch(()=>Alert.alert(\"Cannot open dialler\")))}\n {r.mine&&r.state!==\"DECLINED\"&&btn(move?\"Withdraw request\":\"Mark resolved\",()=>Alert.alert(\"Close this record?\",r.title,[{text:\"Cancel\"},{text:\"Confirm\",onPress:()=>load({id:r.id,state:\"CLOSED\"})}]),false)}\n </View>)}\n {!guard&&(move||lost)&&<View style={{marginTop:16}}>\n <Text style={{fontSize:18,fontWeight:\"700\"}}>{move?\"Request moving clearance\":\"Report a \"+tab.toLowerCase()+\" item\"}</Text>\n {field(move?\"Move in / out and unit\":\"Item\",title,T)}\n {field(move?\"Items, vehicle and time (WAT)\":\"General description, location and date\",details,D)}\n {move&&field(\"Moving date (YYYY-MM-DD)\",day,Y)}\n {btn(move?\"Send for approval\":\"Post to estate\",()=>load({kind:tab,title,details,day,phone:\"\"}))}\n </View>}\n </ScrollView>\n}\n"
      ]
    ]
  ],
  "api/src/notices/notices.service.ts": [
    "e53945bcdabb94e586cf16c326e6f86f4a1f7f1b63aff6b82baada6ec1b813aa",
    [
      [
        29,
        5,
        "    const targeted=audience.scope!==\"all\";\n    const targets=targeted||notice.priority===\"EMERGENCY\"?await this.recipients(estateId,audience):[];\n    const event={noticeId:notice.id,priority:notice.priority,sentAt:notice.sentAt.toISOString()};\n    if(targeted){\n      for(const target of targets)this.gateway.emitToUser(target.id,\"notice:new\",event);\n    }else this.gateway.emitToEstate(estateId,\"notice:new\",{...event,title:notice.title,body:notice.body,audience});\n"
      ],
      [
        35,
        1,
        ""
      ],
      [
        77,
        0,
        "    await this.checkAudience(estateId,userId,n.audience);\n"
      ],
      [
        86,
        0,
        "    await this.checkAudience(estateId,userId,n.audience);\n"
      ],
      [
        116,
        0,
        "  private async checkAudience(estateId:string,userId:string,audience:any){\n    if(!audience||audience.scope===\"all\")return;\n    const memberships=await withTenant(estateId,tx=>tx.householdMember.findMany({\n      where:{estateId,userId},include:{unit:{select:{id:true,block:true}}}\n    }));\n    if(!this.applies(audience,new Set(memberships.map(m=>m.unit.block||\"\").filter(Boolean)),new Set(memberships.map(m=>m.unit.id))))throw new NotFoundException();\n  }\n\n"
      ],
      [
        137,
        1,
        "      return [];\n"
      ]
    ]
  ],
  "mobile-resident/src/screens/EmergencyServices.tsx": [
    "3e541e587ea6ac6e8831bea760cc5c94eda4033a32bb6ca8f48ad7b926e4280e",
    [
      [
        1,
        1,
        "import { Alert, Button, Linking, ScrollView, Share, Text, TextInput, View } from \"react-native\";\nimport * as Location from \"expo-location\";\n"
      ],
      [
        4,
        0,
        "\nfunction locationMessage(fix:Location.LocationObject) {\n  const {latitude,longitude,accuracy}=fix.coords;\n  const age=Date.now()-fix.timestamp;\n  if(!Number.isFinite(age)||age< -5000||age>120000||!Number.isFinite(latitude)||!Number.isFinite(longitude)||Math.abs(latitude)>90||Math.abs(longitude)>180) throw Error();\n  const point=latitude.toFixed(6)+\",\"+longitude.toFixed(6);\n  const range=accuracy!=null&&Number.isFinite(accuracy)&&accuracy>0?\"Estimated accuracy: \"+Math.ceil(accuracy)+\" m\":\"Accuracy unknown\";\n  return [\"I need help. My approximate location at \"+new Date(fix.timestamp).toUTCString(),point,range,\"https://www.google.com/maps?q=\"+point].join(\"\\n\");\n}\n\ntype Trusted={id:string;name:string;phoneE164:string};\nfunction phoneFor(raw:string){\n  const n=raw.replace(/[ ()-]/g,\"\");\n  if(/^0[789]\\d{9}$/.test(n))return \"+234\"+n.slice(1);\n  return /^\\+[1-9]\\d{7,14}$/.test(n)?n:\"\";\n}\nfunction LocationCard(){\n  const [people,setPeople]=useState<Trusted[]>([]);\n  const [name,setName]=useState(\"\"),[phone,setPhone]=useState(\"\");\n  const [loading,setLoading]=useState(true),[failed,setFailed]=useState(false);\n  const [editing,setEditing]=useState(false);\n  async function refresh(){\n    setLoading(true);\n    try{\n      const rows=await api<Trusted[]>(\"/me/contacts\");\n      setPeople(rows.filter(c=>!!phoneFor(c.phoneE164)));setFailed(false);\n    }catch{setFailed(true);setPeople([]);}\n    finally{setLoading(false);}\n  }\n  useEffect(()=>{void refresh();},[]);\n  async function save(){\n    const phoneE164=phoneFor(phone);\n    if(!name.trim()||!phoneE164)return Alert.alert(\"Check contact\",\"Enter a name and a Nigerian mobile number or an international number starting with +.\");\n    if(people.some(c=>phoneFor(c.phoneE164)===phoneE164))return Alert.alert(\"Number already saved\");\n    setLoading(true);\n    try{\n      const row=await api<Trusted>(\"/me/contacts\",{method:\"POST\",body:JSON.stringify({name:name.trim(),phoneE164})});\n      setPeople(old=>[...old,row]);setEditing(false);setName(\"\");setPhone(\"\");\n    }catch{Alert.alert(\"Save not confirmed\",\"Check the refreshed list before trying again.\");await refresh();}\n    finally{setLoading(false);}\n  }\n  function remove(c:Trusted){\n    Alert.alert(\"Remove trusted contact?\",c.name+\" \u00b7 \"+c.phoneE164,[\n      {text:\"Keep\",style:\"cancel\"},{text:\"Remove\",style:\"destructive\",onPress:async()=>{\n        setLoading(true);\n        try{await api(\"/me/contacts/\"+encodeURIComponent(c.id),{method:\"DELETE\"});setPeople(old=>old.filter(x=>x.id!==c.id));}\n        catch{Alert.alert(\"Removal not confirmed\",\"Check the list again.\");await refresh();}\n        finally{setLoading(false);}\n      }}\n    ]);\n  }\n  const [busy,setBusy]=useState(false);\n  const [fix,setFix]=useState<Location.LocationObject|null>(null);\n  const [info,setInfo]=useState(\"\");\n  async function locate(){\n    setBusy(true);setFix(null);setInfo(\"\");\n    let timer:ReturnType<typeof setTimeout>|undefined;\n    try{\n      const permission=await Location.requestForegroundPermissionsAsync();\n      if(permission.status!==\"granted\"){setInfo(\"Location permission denied. You can still call and describe a nearby landmark.\");return;}\n      const point=await Promise.race([\n        Location.getCurrentPositionAsync({accuracy:Location.Accuracy.High}),\n        new Promise<never>((_,reject)=>{timer=setTimeout(()=>reject(Error()),15000);})\n      ]);\n      setInfo(locationMessage(point));setFix(point);\n    }catch{setInfo(\"No recent location available. Try again or give a landmark by phone.\");}\n    finally{if(timer)clearTimeout(timer);setBusy(false);}\n  }\n  async function share(person?:Trusted){\n    if(!fix)return;\n    let message:string;\n    try{message=locationMessage(fix);}\n    catch{setFix(null);setInfo(\"Location is out of date. Get a new location.\");return;}\n    if(person){\n      const target=phoneFor(person.phoneE164);\n      if(!target)return;\n      try{await Linking.openURL(\"sms:\"+target+\"?body=\"+encodeURIComponent(message));}\n      catch{Alert.alert(\"Could not open Messages\",\"Use the sharing button or call directly.\");}\n      return;\n    }\n    try{await Share.share({message});}catch{Alert.alert(\"Could not open sharing\",\"You can read the coordinates over the phone.\");}\n  }\n  return <View style={{backgroundColor:\"white\",padding:14,gap:8,borderRadius:12}}>\n    <Text style={{fontSize:18,fontWeight:\"700\"}}>Share my location</Text>\n    <Text>Preview a one-time message. Choose a trusted contact and send it yourself. This does not dispatch help.</Text>\n    <Button title={busy?\"Finding location\u2026\":fix?\"Refresh location\":\"Preview my location\"} disabled={busy} onPress={locate}/>\n    {!!info&&<Text selectable>{info}</Text>}\n    {fix&&<><Button title=\"Choose who to share with\" onPress={()=>share()}/><Button title=\"Clear preview\" onPress={()=>{setFix(null);setInfo(\"\");}}/></>}\n    <Text style={{fontSize:18,fontWeight:\"700\",marginTop:12}}>Trusted contacts</Text>\n    <Text>Saved to your Nexus account. Panic alerts may also reach these numbers if SMS is configured.</Text>\n    {loading?<Text>Updating contacts\u2026</Text>:failed?<Button title=\"Retry loading contacts\" onPress={refresh}/>:<>\n      {people.map(c=><View key={c.id} style={{paddingVertical:10,gap:6,borderTopWidth:1,borderColor:\"#ddd\"}}>\n        <Text style={{fontWeight:\"700\"}}>{c.name}</Text><Text selectable>{c.phoneE164}</Text>\n        <Button title={\"Call \"+c.name} onPress={()=>Linking.openURL(\"tel:\"+phoneFor(c.phoneE164)).catch(()=>Alert.alert(\"Dial manually\",c.phoneE164))}/>\n        {fix&&<Button title={\"Draft location SMS to \"+c.name} onPress={()=>share(c)}/>}\n        <Button color=\"#983138\" title=\"Remove\" onPress={()=>remove(c)}/>\n      </View>)}\n      {editing?<><TextInput accessibilityLabel=\"Contact name\" placeholder=\"Name\" maxLength={120} value={name} onChangeText={setName} style={{borderWidth:1,padding:12}}/>\n        <TextInput accessibilityLabel=\"Contact number\" placeholder=\"080\u2026 or +234\u2026\" keyboardType=\"phone-pad\" maxLength={25} value={phone} onChangeText={setPhone} style={{borderWidth:1,padding:12}}/>\n        <Button title=\"Save trusted contact\" onPress={save}/>\n        <Button title=\"Cancel\" onPress={()=>{setEditing(false);setName(\"\");setPhone(\"\");}}/>\n      </>:<Button title=\"Add trusted contact\" onPress={()=>setEditing(true)}/>}\n    </>}\n  </View>;\n}\n"
      ],
      [
        21,
        0,
        "    <Button color=\"#a5162b\" title=\"Nigeria emergency \u00b7 Dial 112\" onPress={()=>Linking.openURL(\"tel:112\").catch(()=>Alert.alert(\"Dial manually\",\"112\"))}/>\n    <LocationCard/>\n"
      ]
    ]
  ],
  "api/src/visits/visits.controller.ts": [
    "24a156669c9884463629e32adb886002826ad5af9e2aef0827db9856c8323dad",
    [
      [
        16,
        0,
        "\n  @Roles(\"RESIDENT\",\"HOUSEHOLD_MEMBER\") @Get(\"mine\")\n  mine(@CurrentUser() u: AuthUser) {\n    return this.visits.mine(requireEstate(u),u.userId);\n  }\n"
      ]
    ]
  ],
  "api/src/visits/visits.service.ts": [
    "9f9020aecb06b74e3c0887ef60a6690e8104b9e492212f7395133675ec2aeb37",
    [
      [
        9,
        0,
        "  async mine(estateId:string,hostUserId:string){\n    if(!hostUserId || !estateId) throw new BadRequestException(\"Missing resident\");\n    return withTenant(estateId,tx=>tx.visitLog.findMany({\n      where:{estateId,hostUserId,enteredAt:{not:null}},\n      select:{id:true,visitorName:true,enteredAt:true,checkOutAt:true},\n      orderBy:[{enteredAt:\"desc\"},{id:\"desc\"}],take:100\n    }));\n  }\n\n"
      ],
      [
        215,
        0,
        "        select:{id:true,visitorName:true,enteredAt:true,pass:{select:{validTo:true}}},\n"
      ]
    ]
  ],
  "api/src/auth/auth.service.ts": [
    "46d036a89ed1ea6614995234b52a1496a862e926975898ebf7395c9bb9d9dade",
    [
      [
        69,
        1,
        "  private async limitAttempts(phone: string, ip: string, scope: string) {\n"
      ],
      [
        79,
        1,
        "    await this.limitAttempts(phone,ip,\"guardInvite\");\n"
      ],
      [
        103,
        1,
        "    await this.limitAttempts(phone,ip,\"guardActivate\");\n"
      ],
      [
        119,
        1,
        "    const key=await this.limitAttempts(phone,ip,\"guardSignIn\");\n"
      ],
      [
        126,
        0,
        "    return { ...tokens, user: sanitize(user) };\n  }\n  async inviteResident(actor: AuthUser & {impersonatedBy?:string|null}, phone: string, ip: string) {\n    if (!actor.estateId || actor.role!==\"ESTATE_ADMIN\" || actor.impersonatedBy) throw new ForbiddenException();\n    const estateId=actor.estateId;\n    await this.limitAttempts(phone,ip,\"residentInvite\");\n    const code=String(randomInt(1000000000,10000000000));\n    const marker=\"setup:\"+ (Date.now()+600000) +\":\"+await bcrypt.hash(code,10);\n    const name=await withTenant(estateId,async tx=>{\n      const admin=await tx.user.findFirst({where:{id:actor.userId,estateId,role:\"ESTATE_ADMIN\",status:\"ACTIVE\",deletedAt:null}});\n      if(!admin) throw new ForbiddenException();\n      const where={estateId,phoneE164:phone,role:{in:[\"RESIDENT\" as const,\"HOUSEHOLD_MEMBER\" as const]},status:\"ACTIVE\" as const,deletedAt:null};\n      const u=await tx.user.findFirst({where});\n      if(!u || (u.passwordHash && !u.passwordHash.startsWith(\"setup:\"))) throw new NotFoundException(\"No active resident awaiting first PASSWORD at this number.\");\n      const result=await tx.user.updateMany({where:{...where,id:u.id,passwordHash:u.passwordHash},data:{passwordHash:marker}});\n      if(result.count!==1) throw new ForbiddenException();\n      await tx.auditLog.create({data:{estateId,actorId:actor.userId,actorRole:actor.role,action:\"RESIDENT_SETUP_ISSUED\",entityType:\"User\",entityId:u.id,ip}});\n      return u.name;\n    });\n    return {code,name};\n  }\n  private async activeResident(phone:string) {\n    return this.prisma.$transaction(async tx=>{\n      await tx.$executeRaw`SELECT set_config('app.bypass_rls', 'on', true)`;\n      const rows=await tx.user.findMany({where:{phoneE164:phone,deletedAt:null,status:\"ACTIVE\",role:{in:[\"RESIDENT\",\"HOUSEHOLD_MEMBER\"]}},take:2});\n      return rows.length===1 ? rows[0] : undefined;\n    });\n  }\n  async activateResident(phone:string,code:string,password:string,ip:string){\n    await this.limitAttempts(phone,ip,\"residentActivate\");\n    const u=await this.activeResident(phone);\n    const fail=new UnauthorizedException(\"Check the phone and setup code, or request a new code.\");\n    if(!u?.estateId || ![\"RESIDENT\",\"HOUSEHOLD_MEMBER\"].includes(u.role) || !u.passwordHash?.startsWith(\"setup:\"))throw fail;\n    const [,expiry,hash]=u.passwordHash.split(\":\");\n    if(!(Number(expiry)>Date.now()) || !await bcrypt.compare(code,hash))throw fail;\n    const passwordHash=\"resident:\"+await bcrypt.hash(createHash(\"sha256\").update(password).digest(\"hex\"),12),estateId=u.estateId;\n    await withTenant(estateId,async tx=>{\n      if(Number(expiry)<=Date.now())throw fail;\n      const result=await tx.user.updateMany({where:{id:u.id,estateId,phoneE164:phone,role:u.role,deletedAt:null,status:\"ACTIVE\",passwordHash:u.passwordHash},data:{passwordHash}});\n      if(result.count!==1)throw fail;\n      await tx.auditLog.create({data:{estateId,actorId:u.id,actorRole:u.role,action:\"RESIDENT_PASSWORD_SET\",entityType:\"User\",entityId:u.id,ip}});\n    });\n    return {ok:true};\n  }\n  async verifyResidentPassword(phone: string, password: string, ip: string) {\n    const key=await this.limitAttempts(phone,ip,\"residentSignIn\");\n    const user=await this.activeResident(phone);\n    if(!user?.estateId || !user.passwordHash || !user.passwordHash.startsWith(\"resident:\") || !await bcrypt.compare(createHash(\"sha256\").update(password).digest(\"hex\"),user.passwordHash.slice(9)))\n      throw new UnauthorizedException(\"Invalid phone or PASSWORD.\");\n    await this.redis.del(key);\n    const tokens = await this.tokens.issue({ id: user.id, estateId: user.estateId, role: user.role });\n    await this.audit.log({ estateId: user.estateId, actorId: user.id, actorRole: user.role, action: \"LOGIN_SUCCESS\", entityType: \"User\", entityId: user.id, after: { method: \"password\" }, ip });\n"
      ]
    ]
  ],
  "api/src/auth/auth.controller.ts": [
    "517370cb6f0298c3c74d3f79bf8e8faa68a496e9dbf57f658056dc092e5cb1cd",
    [
      [
        0,
        0,
        "import { Length, Matches, IsString } from \"class-validator\";\n"
      ],
      [
        14,
        0,
        "class ResidentPasswordDto extends OtpRequestDto {\n @IsString() @Length(12,128) @Matches(/\\S/) password!:string;\n}\nclass ResidentActivationDto extends ResidentPasswordDto {\n @IsString() @Matches(/^\\d{10}$/) code!:string;\n}\n"
      ],
      [
        46,
        0,
        "\n  @Roles(\"ESTATE_ADMIN\") @Post(\"resident/password/invite\") @HttpCode(200) @Header(\"Cache-Control\",\"no-store\")\n  inviteResident(@CurrentUser() actor:AuthUser,@Body() dto:OtpRequestDto,@Req() req:Request){\n    return this.auth.inviteResident(actor,dto.phone,req.ip??\"\");\n  }\n  @Public() @Post(\"resident/password/activate\") @HttpCode(200)\n  activateResident(@Body() dto:ResidentActivationDto,@Req() req:Request){\n    return this.auth.activateResident(dto.phone,dto.code,dto.password,req.ip??\"\");\n  }\n  @Public() @Post(\"resident/password/verify\") @HttpCode(200)\n  loginResident(@Body() dto:ResidentPasswordDto,@Req() req:Request){\n    return this.auth.verifyResidentPassword(dto.phone,dto.password,req.ip??\"\");\n  }\n"
      ]
    ]
  ],
  "api/src/passes/passes.service.ts": [
    "2c2e72b2f809e9d39a2664a8b3fecd8c70308a37e93bb60a615e1ac70f907ab6",
    [
      [
        0,
        0,
        "import { randomInt } from \"node:crypto\";\n"
      ],
      [
        15,
        1,
        "      const code = String(randomInt(100000,1000000));\n"
      ],
      [
        71,
        1,
        "          after: { guestName: dto.guestName, validFrom: from, validTo: to }, ip\n"
      ],
      [
        86,
        1,
        "      const used = new Set((await tx.visitLog.findMany({\n        where: {estateId, passId:{in:passes.map(p=>p.id)}}, select:{passId:true}\n      })).map(v=>v.passId));\n      return passes.map(p=>this.withShareLinks({...p,used:used.has(p.id)}));\n"
      ],
      [
        97,
        1,
        "    const used = !!await withTenant(estateId,tx=>tx.visitLog.findFirst({where:{estateId,passId},select:{id:true}}));\n    return this.withShareLinks({...pass,used});\n"
      ],
      [
        134,
        1,
        "      if (dto.code && /^\\d{6}$/.test(dto.code)) {\n        const at = new Date();\n        const matches = await tx.guestPass.findMany({ where: { estateId, code: dto.code, deletedAt: null,\n          status: \"ACTIVE\", validFrom: { lte: at }, validTo: { gt: at } }, take: 2 });\n        return matches.length === 1 ? matches[0] : null;\n      }\n"
      ],
      [
        137,
        1,
        "    if (!pass || pass.deletedAt) return { valid: false, reason: \"not_found\" };\n"
      ],
      [
        141,
        1,
        "    if (now >= pass.validTo) return { valid: false, reason: \"expired\", pass };\n"
      ],
      [
        154,
        8,
        "    const start = new Date(pass.validFrom).toLocaleString(\"en-GB\", {timeZone:\"Africa/Lagos\"});\n    const expiry = new Date(pass.validTo).toLocaleString(\"en-GB\", {timeZone:\"Africa/Lagos\"});\n    const shareMessage = `Nexus visitor pass for ${pass.guestName}. Gate code: ${pass.code}. Valid from ${start} until ${expiry} WAT (Abuja). Show this code to the guard. Please do not forward it.`;\n    const whatsappUrl = \"https://wa.me/?text=\" + encodeURIComponent(shareMessage);\n    return { ...pass, shareUrl, whatsappUrl, shareMessage };\n"
      ]
    ]
  ],
  "admin/app/onboarding/page.tsx": [
    "572bc9479b4a42efce17b2a7d975f78d131eafe64fd15c2f990bcf4f9f591034",
    [
      [
        156,
        0,
        "        <ResidentSetup />\n"
      ],
      [
        187,
        0,
        "\nfunction ResidentSetup(){\n const [phone,setPhone]=useState(\"\"),[busy,wait]=useState(false),[error,show]=useState(\"\");\n const [invite,set]=useState<{name:string;code:string}>();\n useEffect(()=>{\n   if(!invite)return;\n   const timer=setTimeout(()=>set(undefined),600000);\n   return ()=>clearTimeout(timer);\n },[invite]);\n return <section className=\"bg-white border rounded-lg p-6 space-y-3\">\n <h2 className=\"text-xl font-semibold text-navy\">4. Set up resident password</h2>\n <p>For an existing resident without a password. Verify their identity in person before sharing the setup code. A new code replaces the previous one.</p>\n <form className=\"flex flex-wrap gap-2\" onSubmit={async e=>{\n   e.preventDefault();if(busy)return;\n   wait(true);show(\"\");set(undefined);\n   try{set(await api<{name:string;code:string}>(\"/auth/resident/password/invite\",{method:\"POST\",body:JSON.stringify({phone:phone.replace(/[\\s()-]/g,\"\")})}))}\n   catch(err){show(errorMessage(err))}finally{wait(false)}\n }}>\n <input className=\"border rounded p-2\" aria-label=\"Registered resident phone\" placeholder=\"+234...\" type=\"tel\" required disabled={busy} value={phone} onChange={e=>{setPhone(e.target.value);set(undefined)}}/>\n <button disabled={busy} className=\"bg-amber rounded p-2\">{busy?\"Creating\u2026\":\"Create resident setup code\"}</button></form>\n {error&&<p role=\"alert\">{error}</p>}\n {invite&&<div className=\"bg-slate-100 p-4 rounded\"><p>{invite.name} \u00b7 {phone}</p>\n <strong className=\"text-2xl tracking-widest\">{invite.code}</strong>\n <p>Valid once for 10 minutes. In Resident, tap First time? Set my password.</p>\n <button className=\"underline\" onClick={()=>set(undefined)}>Hide code</button></div>}\n </section>\n}\n"
      ]
    ]
  ],
  "mobile-resident/src/screens/LoginScreen.tsx": [
    "6c5ae090705e6b988cceece2a4594fe00edc82d28985d77200ec31454b8651bd",
    [
      [
        1,
        1,
        "import { ScrollView, View, Text, TextInput, TouchableOpacity, StyleSheet, Alert } from \"react-native\";\n"
      ],
      [
        11,
        0,
        "  const [mode,change]=useState<\"login\"|\"setup\"|\"sms\">(\"login\");\n  const [password,setPassword]=useState(\"\"),[confirm,repeat]=useState(\"\");\n  function switchMode(next:typeof mode){\n    setPassword(\"\");repeat(\"\");setCode(\"\");setStage(\"phone\");change(next);\n  }\n  async function submit(){\n    if(loading)return;\n    if(!/^\\+[1-9]\\d{7,14}$/.test(phone))return Alert.alert(\"Use the registered number starting with +234, without the first 0.\");\n    if(mode===\"setup\" && (!/^\\d{10}$/.test(code)||password.length<12||!password.trim()||confirm!==password))\n      return Alert.alert(\"Enter the 10-digit setup code and the same password (12\u2013128 characters) twice.\");\n    if(mode===\"login\"&&password.length<12)return Alert.alert(\"Enter your password.\");\n    setLoading(true);\n    try{\n      if(mode===\"setup\"){\n        await api(\"/auth/resident/password/activate\",{method:\"POST\",body:JSON.stringify({phone,code,password})});\n        switchMode(\"login\");Alert.alert(\"Password saved\",\"Sign in with your new password.\");return;\n      }\n      const res=await api<{accessToken:string;refreshToken:string}>(\"/auth/resident/password/verify\",{method:\"POST\",body:JSON.stringify({phone,password})});\n      await setTokens(res.accessToken,res.refreshToken);\n      setPassword(\"\");registerForPush().catch(()=>{});onLoggedIn();\n    }catch(e){Alert.alert(\"Resident access\",(e as Error).message)}\n    finally{setLoading(false)}\n  }\n"
      ],
      [
        33,
        3,
        "    <ScrollView keyboardShouldPersistTaps=\"handled\" style={{backgroundColor:\"#0F2A44\"}} contentContainerStyle={[s.c,{flex:0,flexGrow:1}]}>\n      <Text style={s.t}>OikusNexus Resident</Text>\n      {mode!==\"sms\"?<>\n      <Text style={{color:\"white\",marginBottom:12}}>{mode===\"setup\"?\"Get a setup code from your estate admin. Choose a private password.\":\"Sign in with your registered number and password.\"}</Text>\n      <TextInput style={s.i} placeholder=\"+234...\" placeholderTextColor=\"#666\" keyboardType=\"phone-pad\" value={phone} onChangeText={v=>setPhone(v.replace(/[\\s()-]/g,\"\"))}/>\n      {mode===\"setup\"&&<TextInput style={s.i} placeholder=\"10-digit setup code\" placeholderTextColor=\"#666\" secureTextEntry keyboardType=\"number-pad\" maxLength={10} value={code} onChangeText={setCode}/>}\n      <TextInput style={s.i} placeholder={mode===\"setup\"?\"New password (12+ characters)\":\"password\"} placeholderTextColor=\"#666\" secureTextEntry autoCapitalize=\"none\" autoCorrect={false} maxLength={128} value={password} onChangeText={setPassword}/>\n      {mode===\"setup\"&&<TextInput style={s.i} placeholder=\"Confirm password\" placeholderTextColor=\"#666\" secureTextEntry autoCapitalize=\"none\" autoCorrect={false} maxLength={128} value={confirm} onChangeText={repeat}/>}\n      <TouchableOpacity style={s.b} disabled={loading} onPress={submit}><Text style={s.bt}>{loading?\"\u2026\":mode===\"setup\"?\"Save password\":\"Sign in\"}</Text></TouchableOpacity>\n      </>:stage === \"phone\" ? (\n"
      ],
      [
        52,
        1,
        "    <TouchableOpacity disabled={loading} onPress={()=>switchMode(mode===\"login\"?\"setup\":\"login\")}><Text style={{color:\"white\",paddingVertical:18}}>{mode===\"login\"?\"First time? Set my password\":\"Back to password sign-in\"}</Text></TouchableOpacity>\n    {mode===\"login\"&&<TouchableOpacity disabled={loading} onPress={()=>switchMode(\"sms\")}><Text style={{color:\"white\"}}>Use SMS if enabled</Text></TouchableOpacity>}\n    </ScrollView>\n"
      ],
      [
        58,
        1,
        "  t: { color: \"#F5A623\", fontSize: 28, fontWeight: \"700\", marginBottom: 32 },\n"
      ]
    ]
  ],
  "mobile-resident/src/screens/CreatePassScreen.tsx": [
    "a28f3cf643bc972f676ca2cc27032c23aae833576a126015d4bab8890b7c8f7c",
    [
      [
        0,
        2,
        "import { useState, useEffect, useRef } from \"react\";\nimport { View, Text, TextInput, TouchableOpacity, StyleSheet, Alert, ScrollView, Linking, Share } from \"react-native\";\n"
      ],
      [
        3,
        0,
        "\nfunction wat(ms:number){\n  return new Date(ms+3600000).toISOString().slice(0,16).replace(\"T\",\" \");\n}\nfunction startAt(day:string,time:string){\n  const value=day+\" \"+time;\n  const ms=Date.parse(day+\"T\"+time+\":00+01:00\");\n  return Number.isFinite(ms)&&wat(ms)===value?ms:NaN;\n}\n"
      ],
      [
        9,
        0,
        "  const [later,setLater]=useState(false);\n  const [day,setDay]=useState(()=>wat(Date.now()+86400000).slice(0,10));\n  const [time,setTime]=useState(\"09:00\");\n"
      ],
      [
        15,
        6,
        "  type Entry={id:string;visitorName:string;enteredAt:string;checkOutAt:string|null};\n  const [entries,setEntries]=useState<Entry[]|null>(null);\n  const [openOnly,setOpenOnly]=useState(false);\n  const [search,setSearch]=useState(\"\");\n  const [returning,setReturning]=useState(false);\n  function inviteAgain(name:string){\n    function prepare(){\n      setGuestName(name.trim());setGuestPhone(\"\");setPurpose(\"\");\n      setLater(false);setDay(wat(Date.now()+86400000).slice(0,10));\n      setTime(\"09:00\");setHoursValid(\"4\");setResult(null);\n      setEntries(null);setHistory(null);setSearch(\"\");setFilter(\"All\");setOpenOnly(false);\n      setReturning(true);\n    }\n    if(guestName||guestPhone||purpose||later||hoursValid!==\"4\"){\n      Alert.alert(\"Start a new invitation?\", \"Replace the current form with a new invitation for \"+name+\"? Existing passes stay unchanged.\",[\n        {text:\"Keep form\",style:\"cancel\"},{text:\"Start new\",onPress:prepare}\n      ]);\n    }else prepare();\n  }\n  const [asOf,setAsOf]=useState(\"\");\n  async function activity(){\n    setBusy(true);\n    try {\n      const rows=await api<Entry[]>(\"/visits/mine\");\n      if(!Array.isArray(rows)) throw new Error();\n      setEntries(rows);setAsOf(wat(Date.now()));\n    }catch{Alert.alert(\"Could not refresh visitor activity\",\"Check your connection and try again. Any previous results may be outdated.\");}\n    finally{setBusy(false);}\n  }\n  const [history,setHistory]=useState<any[]|null>(null);\n  const [filter,setFilter]=useState(\"All\");\n  function stateOf(p:any){\n    if(p.used) return \"Used\";\n    if(p.status===\"REVOKED\") return \"Cancelled\";\n    if(p.status!==\"ACTIVE\" || !(Date.parse(p.validTo)>Date.now())) return \"Expired\";\n    return Date.parse(p.validFrom)<=Date.now()?\"Active\":\"Scheduled\";\n  }\n  async function loadPasses(){\n    setBusy(true);\n    try { setHistory(await api<any[]>(\"/passes\")); setResult(null); }\n    catch { Alert.alert(\"Could not load passes\",\"Check your connection and try again.\"); }\n    finally {setBusy(false);}\n  }\n  function cancelPass(p:any){\n    Alert.alert(\"Cancel visitor pass?\", \"Cancel the pass for \"+p.guestName+\"? This cannot be undone.\",[\n      {text:\"Keep pass\",style:\"cancel\"},\n      {text:\"Cancel pass\",style:\"destructive\",onPress:async()=>{\n        setBusy(true);\n        try {\n          const reply=await api<{status:string}>(\"/passes/\"+encodeURIComponent(p.id)+\"/revoke\",{method:\"POST\",body:\"{}\"});\n          if(reply.status!==\"REVOKED\") throw new Error();\n          setHistory(old=>old?.map(item=>item.id===p.id?{...item,status:\"REVOKED\"}:item)??null);\n          Alert.alert(\"Pass cancelled\");\n        } catch {Alert.alert(\"Cancellation not confirmed\",\"Refresh your passes before trying again.\");}\n        finally {setBusy(false);}\n      }}\n    ]);\n  }\n\n  const [selectedUnit,choose]=useState(\"\");\n  const allowed=(me?.household??[]).filter((h:any)=>h.permissions?.createPass!==false);\n  const unitName=(h:any)=>[h.unit.block,h.unit.label].filter(Boolean).join(\" \");\n  const [review,setReview]=useState<{unitId:string;start:number;hours:number}|null>(null);\n  const issuing=useRef(false);\n  function submit() {\n    const unitId=allowed.length===1?allowed[0].unit.id:allowed.find((h:any)=>h.unit.id===selectedUnit)?.unit.id;\n    if (!unitId) { Alert.alert(\"Visitor pass\",allowed.length?\"Choose your unit.\":\"No eligible unit found. Check with your estate admin.\"); return; }\n    if (!guestName.trim()) { Alert.alert(\"Missing\", \"Guest name required.\"); return; }\n    const hours = Number(hoursValid);\n    if (!Number.isInteger(hours) || hours < 1 || hours > 720) return Alert.alert(\"Enter 1 to 720 hours.\");\n    const now = later?startAt(day.trim(),time.trim()):Date.now();\n    if(later&&(!Number.isFinite(now)||now<=Date.now())) return Alert.alert(\"Choose a future start\",\"Use YYYY-MM-DD and 24-hour HH:MM in Abuja time.\");\n    if(guestName.trim().length>120||purpose.length>300) return Alert.alert(\"Use up to 120 characters for the name and 300 for the purpose.\");\n    setReview({unitId,start:now,hours});\n  }\n\n  async function issue(){\n    if(!review||issuing.current)return;\n    const {unitId,start,hours}=review;\n    if(later&&start<=Date.now()){\n      setReview(null);Alert.alert(\"Start time has passed\",\"Choose a new time and review again.\");return;\n    }\n    const now=later?start:Date.now();\n    issuing.current=true;\n"
      ],
      [
        26,
        2,
        "          unitId, guestName: guestName.trim(),\n          guestPhone: guestPhone.trim() || undefined,\n"
      ],
      [
        34,
        2,
        "    } catch { Alert.alert(\"Pass not confirmed\",\"Check My visitor passes before trying again to avoid creating a duplicate.\"); }\n    finally { setReview(null); issuing.current=false; setBusy(false); }\n"
      ],
      [
        38,
        0,
        "  async function sendPass(whatsapp: boolean, selected=result) {\n    try {\n      const pass = await api<any>(\"/passes/\" + encodeURIComponent(selected.id));\n      if (![\"Active\",\"Scheduled\"].includes(stateOf(pass)) || !(Date.parse(pass.validTo) > Date.now()) || !/^\\d{6}$/.test(pass.code))\n        return Alert.alert(\"Pass unavailable\", \"Check the pass status before sharing.\");\n      const message = `Nexus visitor pass for ${pass.guestName}. Gate code: ${pass.code}. Valid from ${wat(Date.parse(pass.validFrom))} until ${wat(Date.parse(pass.validTo))} WAT (Abuja). Show this to the guard. Please do not forward it.`;\n      if (whatsapp) await Linking.openURL(\"whatsapp://send?text=\" + encodeURIComponent(message));\n      else await Share.share({ message });\n    } catch {\n      Alert.alert(\"Could not share\", \"Check your connection and try again, or use the other sharing option.\");\n    }\n  }\n\n  if(review) return <ScrollView key=\"review\" style={s.c} contentContainerStyle={{paddingBottom:110}}>\n    <Text style={s.t}>Review visitor pass</Text>\n    <View style={s.card}>\n      <Text style={s.cardLbl}>Unit</Text><Text style={s.cardVal}>{unitName(allowed.find((h:any)=>h.unit.id===review.unitId))}</Text>\n      <Text style={s.cardLbl}>Guest</Text><Text style={s.cardVal}>{guestName.trim()}</Text>\n      {!!guestPhone.trim()&&<Text style={s.cardVal}>{guestPhone.trim()}</Text>}\n      {!!purpose.trim()&&<Text style={s.cardVal}>{purpose.trim()}</Text>}\n      <Text style={s.cardLbl}>Starts \u00b7 Abuja (WAT)</Text>\n      <Text style={s.cardVal}>{later?wat(review.start):\"When you confirm\"}</Text>\n      <Text style={s.cardLbl}>Duration</Text>\n      <Text style={s.cardVal}>{review.hours} {review.hours===1?\"hour\":\"hours\"}</Text>\n      <Text style={s.cardLbl}>{later?\"Expires\":\"Estimated expiry\"} \u00b7 Abuja (WAT)</Text>\n      <Text style={s.cardVal}>{wat(review.start+review.hours*3600000)}</Text>\n    </View>\n    <Text style={s.label}>This creates a single-use pass. You choose who to share it with afterwards.</Text>\n    <TouchableOpacity style={s.b} disabled={busy} onPress={issue}><Text style={s.bt}>{busy?\"Creating\u2026\":\"Confirm and create pass\"}</Text></TouchableOpacity>\n    <TouchableOpacity style={{paddingVertical:24}} disabled={busy} onPress={()=>setReview(null)}><Text style={s.backT}>\u2190 Edit details</Text></TouchableOpacity>\n  </ScrollView>;\n\n  if(entries!==null){\n    const rows=entries.filter(e=>(!openOnly||!e.checkOutAt)&&e.visitorName.toLowerCase().includes(search.trim().toLowerCase()));\n    return <ScrollView key={entries!==null?\"activity\":\"history\"} style={s.c} contentContainerStyle={{paddingBottom:110}}>\n      <TouchableOpacity disabled={busy} style={s.back} onPress={()=>setEntries(null)}><Text style={s.backT}>\u2190 Back</Text></TouchableOpacity>\n      <Text style={s.t}>Visitor activity</Text>\n      <Text style={s.label}>Your last 100 recorded entries \u00b7 Abuja time</Text>\n      <Text style={s.label}>Last refreshed {asOf} WAT</Text>\n      <TouchableOpacity disabled={busy} onPress={activity} style={s.b}><Text style={s.bt}>{busy?\"Refreshing\u2026\":\"Refresh\"}</Text></TouchableOpacity>\n      <TouchableOpacity style={{paddingVertical:18}} onPress={()=>setOpenOnly(!openOnly)}><Text style={s.backT}>{openOnly?\"Show all visits\":\"Show only visits without checkout\"}</Text></TouchableOpacity>\n      <TextInput style={s.i} placeholder=\"Search visitor names\" accessibilityLabel=\"Search visitor names\" value={search} onChangeText={setSearch}/>\n      {!rows.length&&<Text style={s.label}>{search.trim()?\"No matching visitors.\":openOnly?\"No missing checkouts in these records.\":\"No entries recorded yet.\"}</Text>}\n      {rows.map(e=><View key={e.id} style={s.card}>\n        <Text style={s.cardVal}>{e.visitorName}</Text>\n        <Text style={s.cardLbl}>Entered: {wat(Date.parse(e.enteredAt))}</Text>\n        <Text style={s.cardLbl}>{e.checkOutAt?\"Checked out: \"+wat(Date.parse(e.checkOutAt)):\"No checkout recorded\"}</Text>\n        <TouchableOpacity disabled={busy} style={s.b} onPress={()=>inviteAgain(e.visitorName)}><Text style={s.bt}>Invite again</Text></TouchableOpacity>\n      </View>)}\n    </ScrollView>;\n  }\n  if(history!==null){\n    const shown=history.filter(p=>filter===\"All\"||stateOf(p)===filter);\n    return <ScrollView key={entries!==null?\"activity\":\"history\"} style={s.c} contentContainerStyle={{paddingBottom:110}}>\n      <TouchableOpacity disabled={busy} onPress={()=>setHistory(null)} style={s.back}><Text style={s.backT}>\u2190 Back</Text></TouchableOpacity>\n      <Text style={s.t}>My visitor passes</Text>\n      <TouchableOpacity disabled={busy} style={s.back} onPress={activity}><Text style={s.backT}>Visitor activity \u2192</Text></TouchableOpacity>\n      <TouchableOpacity disabled={busy} onPress={loadPasses}><Text style={s.backT}>{busy?\"Updating\u2026\":\"Refresh recent passes\"}</Text></TouchableOpacity>\n      <View style={{flexDirection:\"row\",flexWrap:\"wrap\",marginVertical:14}}>\n        {[\"All\",\"Active\",\"Scheduled\",\"Used\",\"Expired\",\"Cancelled\"].map(f=><TouchableOpacity key={f} onPress={()=>setFilter(f)} style={{padding:9}}><Text style={{color:f===filter?\"#F5A623\":\"white\"}}>{f}</Text></TouchableOpacity>)}\n      </View>\n      {!shown.length&&<Text style={s.label}>No matching passes.</Text>}\n      {shown.map(p=><View key={p.id} style={s.card}>\n        <Text style={s.cardVal}>{p.guestName} \u00b7 {stateOf(p)}</Text>\n        <Text style={s.cardLbl}>From {wat(Date.parse(p.validFrom))} to {wat(Date.parse(p.validTo))} WAT</Text>\n        {[\"Active\",\"Scheduled\"].includes(stateOf(p))&&<TouchableOpacity disabled={busy} style={s.b} onPress={()=>sendPass(false,p)}><Text style={s.bt}>Share again</Text></TouchableOpacity>}\n        {[\"Active\",\"Scheduled\"].includes(stateOf(p))&&<TouchableOpacity disabled={busy} onPress={()=>cancelPass(p)}><Text style={{color:\"#982331\",paddingTop:20}}>Cancel pass</Text></TouchableOpacity>}\n        <TouchableOpacity disabled={busy} style={s.b} onPress={()=>inviteAgain(p.guestName)}><Text style={s.bt}>Invite again</Text></TouchableOpacity>\n      </View>)}\n    </ScrollView>;\n  }\n"
      ],
      [
        40,
        1,
        "      <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n        <TouchableOpacity disabled={busy} onPress={loadPasses} style={s.back}><Text style={s.backT}>My visitor passes \u2192</Text></TouchableOpacity>\n"
      ],
      [
        48,
        2,
        "          <Text style={s.cardLbl}>Valid from (Abuja)</Text>\n          <Text style={s.cardVal}>{wat(Date.parse(result.validFrom))}</Text>\n          <Text style={s.cardLbl}>Valid until (Abuja)</Text>\n          <Text style={s.cardVal}>{wat(Date.parse(result.validTo))}</Text>\n"
      ],
      [
        51,
        1,
        "        <TouchableOpacity style={s.b} onPress={() => sendPass(true)}>\n"
      ],
      [
        54,
        0,
        "        <TouchableOpacity style={s.b} onPress={() => sendPass(false)}>\n          <Text style={s.bt}>Share via Telegram or other apps</Text>\n        </TouchableOpacity>\n        <Text style={s.label}>Select only your visitor before sending.</Text>\n"
      ],
      [
        59,
        1,
        "    <ScrollView style={s.c} contentContainerStyle={{paddingBottom:110}}>\n        <TouchableOpacity disabled={busy} onPress={loadPasses} style={s.back}><Text style={s.backT}>My visitor passes \u2192</Text></TouchableOpacity>\n"
      ],
      [
        61,
        1,
        "      <TouchableOpacity disabled={busy} style={s.back} onPress={activity}><Text style={s.backT}>Visitor activity \u2192</Text></TouchableOpacity>\n      <Text style={s.t}>{returning?\"Invite again\":\"New guest pass\"}</Text>\n      {allowed.length>1&&<Text style={s.label}>Choose your unit</Text>}\n      {allowed.map((h:any)=><TouchableOpacity key={h.id} style={s.back} onPress={()=>choose(h.unit.id)}><Text style={s.backT}>{allowed.length===1||selectedUnit===h.unit.id?\"\u2713 \":\"\u25cb \"}{unitName(h)}</Text></TouchableOpacity>)}\n      {returning&&<Text style={s.label}>Only the name was copied. Review the start time and duration, then tap Review pass. Any existing pass stays unchanged.</Text>}\n"
      ],
      [
        68,
        0,
        "      <Text style={s.label}>Start time \u00b7 Abuja (WAT)</Text>\n      <View style={{flexDirection:\"row\"}}>\n        {[\"Now\",\"Schedule\"].map((label,i)=><TouchableOpacity key={label} onPress={()=>setLater(i===1)} style={{padding:14,backgroundColor:later===(i===1)?\"#F5A623\":\"#fff\",borderRadius:8,marginRight:10}}><Text style={s.bt}>{label}</Text></TouchableOpacity>)}\n      </View>\n      {later&&<View>\n        <Text style={s.label}>Date (YYYY-MM-DD)</Text>\n        <TextInput style={s.i} value={day} onChangeText={setDay} maxLength={10}/>\n        <TouchableOpacity onPress={()=>setDay(wat(Date.now()+86400000).slice(0,10))}><Text style={[s.backT,{paddingVertical:10}]}>Use tomorrow</Text></TouchableOpacity>\n        <Text style={s.label}>Time (24-hour HH:MM)</Text>\n        <TextInput style={s.i} value={time} onChangeText={setTime} maxLength={5}/>\n      </View>}\n"
      ],
      [
        71,
        1,
        "        <Text style={s.bt}>{busy ? \"\u2026\" : \"Review pass\"}</Text>\n"
      ]
    ]
  ]
};
for (const [file,[expected,changes]] of Object.entries(patch)){
 const path=root+file;
 if(file.startsWith('mobile-')&&!fs.existsSync(path))continue;
 const old=fs.readFileSync(path,'utf8');
 if(crypto.createHash('sha256').update(old).digest('hex')!==expected)throw Error('Unexpected base version: '+file);
 const lines=old.match(/[^\n]*\n|[^\n]+$/g);
 for(const [start,n,value] of changes.reverse())lines.splice(start,n,value);
 fs.writeFileSync(path,lines.join(''));
}
console.log('M57 Nexus dashboards and resident services installed');
RES57
