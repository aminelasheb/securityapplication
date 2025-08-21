from fastapi import FastAPI, Response
from pydantic import BaseModel, field_validator
import pyotp
import hashlib
import qrcode
import io
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="TOTP Demo API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ---------- Models ----------

class ProvisionIn(BaseModel):
    issuer: str
    account: str
    digits: int = 6
    period: int = 30
    algorithm: str = "SHA1"  # SHA1|SHA256|SHA512

    @field_validator("digits")
    @classmethod
    def check_digits(cls, v):
        if v not in (6, 8):
            raise ValueError("digits must be 6 or 8")
        return v

    @field_validator("algorithm")
    @classmethod
    def check_algo(cls, v):
        v = v.upper()
        if v not in ("SHA1", "SHA256", "SHA512"):
            raise ValueError("algorithm must be SHA1|SHA256|SHA512")
        return v


class ProvisionOut(BaseModel):
    secret: str
    otpauth_uri: str


class VerifyIn(BaseModel):
    secret: str
    code: str
    digits: int = 6
    period: int = 30
    algorithm: str = "SHA1"


class VerifyOut(BaseModel):
    valid: bool
    delta: int | None = None  # time-step drift used


# ---------- Routes ----------

@app.post("/provision", response_model=ProvisionOut)
def provision(p: ProvisionIn):
    """Create new secret + otpauth:// URI"""
    secret = pyotp.random_base32()
    totp = pyotp.TOTP(
        secret,
        digits=p.digits,
        interval=p.period,
        digest=getattr(hashlib, p.algorithm.lower()),
    )
    uri = totp.provisioning_uri(name=p.account, issuer_name=p.issuer)
    return ProvisionOut(secret=secret, otpauth_uri=uri)


@app.get("/qrcode")
def qrcode_png(data: str):
    """Render a QR code PNG for the given otpauth:// URI"""
    img = qrcode.make(data)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return Response(content=buf.getvalue(), media_type="image/png")


@app.post("/verify", response_model=VerifyOut)
def verify(v: VerifyIn):
    """Verify a TOTP code"""
    totp = pyotp.TOTP(
        v.secret,
        digits=v.digits,
        interval=v.period,
        digest=getattr(hashlib, v.algorithm.lower()),
    )
    # Allow ±1 time-step drift
    ok = totp.verify(v.code, valid_window=1)
    return VerifyOut(valid=bool(ok))
