import nodemailer from "nodemailer";

type OtpPurpose = "signup" | "password_reset";

const smtpHost = process.env.SMTP_HOST ?? "";
const smtpPort = Number(process.env.SMTP_PORT ?? "587");
const smtpUser = process.env.SMTP_USER ?? "";
const smtpPass = process.env.SMTP_PASS ?? "";
const smtpFrom = process.env.SMTP_FROM ?? "no-reply@sparrow.expenses";
const overrideTo = process.env.EMAIL_OVERRIDE_TO ?? "";

const transport =
  smtpHost && smtpUser && smtpPass
    ? nodemailer.createTransport({
        host: smtpHost,
        port: smtpPort,
        secure: smtpPort === 465,
        auth: {
          user: smtpUser,
          pass: smtpPass,
        },
      })
    : null;

const formatSubject = (purpose: OtpPurpose) =>
  purpose === "signup" ? "Your Sparrow sign-up code" : "Reset your Sparrow password";

const formatBody = (code: string, purpose: OtpPurpose) => {
  if (purpose === "signup") {
    return `Your Sparrow sign-up code is ${code}. It expires in 10 minutes.`;
  }
  return `Your Sparrow password reset code is ${code}. It expires in 10 minutes.`;
};

export const sendOtpEmail = async (to: string, code: string, purpose: OtpPurpose) => {
  const subject = formatSubject(purpose);
  const text = formatBody(code, purpose);
  const target = overrideTo || to;

  if (!transport) {
    console.warn("[email] SMTP not configured; skipping email send.", { to: target, purpose, code });
    return;
  }

  await transport.sendMail({
    from: smtpFrom,
    to: target,
    subject,
    text,
  });
};
