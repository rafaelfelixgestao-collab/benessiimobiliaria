import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = {
  title: "Benessi Imobiliária | Gestão",
  description: "Plataforma integrada de gestão imobiliária Benessi."
};
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="pt-BR"><body>{children}</body></html>;
}