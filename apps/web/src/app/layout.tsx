import type { Metadata } from "next";
import "./globals.css";
import { BrowserShims } from "@/components/ui/browser-shims";

export const dynamic = "force-dynamic";
export const revalidate = 0;
export const fetchCache = "force-no-store";

export const metadata: Metadata = {
  title: "Sparrow Expenses",
  description: "Private glassmorphic console for managing household finances.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="antialiased bg-background text-foreground">
        <BrowserShims />
        {children}
      </body>
    </html>
  );
}
