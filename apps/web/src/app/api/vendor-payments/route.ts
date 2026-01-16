import { NextResponse } from "next/server";
import { Prisma, VendorPaymentStatus } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { ensureStatementData } from "@/lib/statement-seed";
import { handleApiError } from "@/lib/api";

type VendorPaymentWithAccount = Prisma.VendorPaymentGetPayload<{ include: { account: true } }>;

const mapVendorPayment = (payment: VendorPaymentWithAccount | null) => {
  if (!payment) return null;
  return {
    id: payment.id,
    accountId: payment.accountId ?? null,
    accountName: payment.account?.name ?? null,
    accountCurrency: payment.account?.currency ?? null,
    vendor: payment.vendor,
    service: payment.service,
    amount: Number(payment.amount),
    invoiceDate: payment.invoiceDate.toISOString(),
    dueDate: payment.dueDate ? payment.dueDate.toISOString() : undefined,
    status: payment.status,
    method: payment.method,
    reference: payment.reference ?? "",
  };
};

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureStatementData(user.id, active.folioId);
    const vendorPayments = await prisma.vendorPayment.findMany({
      where: { folioId: active.folioId },
      orderBy: { invoiceDate: "desc" },
      include: { account: true },
    });
    return NextResponse.json({ vendorPayments: vendorPayments.map((payment) => mapVendorPayment(payment)) });
  } catch (error) {
    console.error("Failed to load vendor payments", error);
    return handleApiError(error, "Unable to load vendor payments");
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const amount = Number(body.amount);
    const accountId = typeof body.accountId === "string" ? body.accountId : undefined;
    if (
      !body.vendor ||
      !body.service ||
      !body.invoiceDate ||
      Number.isNaN(amount) ||
      amount <= 0 ||
      !body.method
    ) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const { user, active } = await requireActiveFolio();
    let accountIdToUse: string | undefined;
    if (accountId) {
      const account = await prisma.userAccount.findFirst({ where: { id: accountId, folioId: active.folioId } });
      if (account) accountIdToUse = account.id;
    }
    if (!accountIdToUse) {
      const fallback = await prisma.userAccount.findFirst({
        where: { folioId: active.folioId },
        orderBy: { createdAt: "asc" },
      });
      accountIdToUse = fallback?.id;
    }

    const vendorPayment = await prisma.vendorPayment.create({
      data: {
        userId: user.id,
        folioId: active.folioId,
        accountId: accountIdToUse ?? null,
        vendor: body.vendor,
        service: body.service,
        amount: new Prisma.Decimal(amount.toFixed(2)),
        status: (body.status ?? "DUE") as VendorPaymentStatus,
        method: body.method,
        reference: body.reference ?? null,
        invoiceDate: new Date(body.invoiceDate),
        dueDate: body.dueDate ? new Date(body.dueDate) : null,
      },
    });
    const fullPayment = await prisma.vendorPayment.findUnique({
      where: { id: vendorPayment.id },
      include: { account: true },
    });
    if (accountIdToUse) {
      await prisma.accountTransaction.create({
        data: {
          userId: user.id,
          folioId: active.folioId,
          accountId: accountIdToUse,
          amount: new Prisma.Decimal(amount.toFixed(2)),
          type: "DEBIT",
          description: `${body.vendor} - ${body.service}`,
          reference: body.reference ?? null,
          postedAt: new Date(body.invoiceDate),
        },
      });
    }
    return NextResponse.json({ vendorPayment: mapVendorPayment(fullPayment) });
  } catch (error) {
    console.error("Failed to create vendor payment", error);
    return handleApiError(error, "Unable to create vendor payment");
  }
}
