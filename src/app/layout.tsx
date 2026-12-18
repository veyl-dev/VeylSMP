import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = {
 title: "VeylSMP — Your next adventure",
 description: "A premium Minecraft survival network. Join the VeylSMP community.",
};
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
 return <html lang="en"><body>{children}</body></html>;
}
