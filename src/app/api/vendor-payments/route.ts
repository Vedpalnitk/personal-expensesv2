import { NextResponse } from "next/server";
import { Prisma, VendorPaymentStatus } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";

const mapVendorPayment = (payment: Awaited<ReturnType<typeof prisma.vendorPayment.findFirst>>) => {
  if (!payment) return null;
  return {
    id: payment.id,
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
    const vendorPayments = await prisma.vendorPayment.findMany({
      orderBy: { invoiceDate: "desc" },
    });
    return NextResponse.json({ vendorPayments: vendorPayments.map((payment) => mapVendorPayment(payment)) });
  } catch (error) {
    console.error("Failed to load vendor payments", error);
    return NextResponse.json({ error: "Unable to load vendor payments" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const amount = Number(body.amount);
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
    const userId = await getPrimaryUserId();
    const vendorPayment = await prisma.vendorPayment.create({
      data: {
        userId,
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
    });
    return NextResponse.json({ vendorPayment: mapVendorPayment(fullPayment) });
  } catch (error) {
    console.error("Failed to create vendor payment", error);
    const message = error instanceof Error ? error.message : "Unable to create vendor payment";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
