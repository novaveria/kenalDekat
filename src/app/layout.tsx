import type { Metadata, Viewport } from "next";
import { Baloo_2, Plus_Jakarta_Sans } from "next/font/google";
import "./globals.css";

const display = Baloo_2({
  variable: "--font-display",
  subsets: ["latin"],
  weight: ["500", "600", "700", "800"],
});

const sans = Plus_Jakarta_Sans({
  variable: "--font-sans",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: {
    default: "kenalDekat — Biar Makin Kenal, Biar Makin Ngena",
    template: "%s · kenalDekat",
  },
  description:
    "Game kartu pertanyaan buat deep talk bareng teman, pasangan, atau keluarga. Bisa main bareng sampai 35 orang dalam satu room.",
  applicationName: "kenalDekat",
};

export const viewport: Viewport = {
  themeColor: "#fef9e7",
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="id"
      className={`${display.variable} ${sans.variable} h-full antialiased`}
    >
      <body className="min-h-full flex flex-col">{children}</body>
    </html>
  );
}
