import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = {title:"GlobeCircle | Connect beyond borders",description:"A welcoming global community for culture, language and shared interests."};
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body>{children}</body></html>; }
