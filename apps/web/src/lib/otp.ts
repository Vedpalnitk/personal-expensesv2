import { createHash, randomInt, timingSafeEqual } from "crypto";

const OTP_LENGTH = 6;

export const generateOtpCode = () => {
  const min = 10 ** (OTP_LENGTH - 1);
  const max = 10 ** OTP_LENGTH;
  return String(randomInt(min, max));
};

export const hashOtp = (code: string) => createHash("sha256").update(code).digest("hex");

export const verifyOtp = (code: string, hash: string) => {
  const actual = Buffer.from(hashOtp(code), "hex");
  const expected = Buffer.from(hash, "hex");
  if (actual.length !== expected.length) return false;
  return timingSafeEqual(actual, expected);
};
