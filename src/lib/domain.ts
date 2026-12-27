export const BUSINESS_UNITS = {
  RENTAL_MANAGEMENT: "rental_management",
  SALES_BROKERAGE: "sales_brokerage"
} as const;
export type BusinessUnit = typeof BUSINESS_UNITS[keyof typeof BUSINESS_UNITS];
export type ContactRole = "landlord" | "tenant" | "buyer" | "seller" | "lead" | "supplier" | "team";
export type LeadStage = "new" | "qualification" | "visit" | "proposal" | "negotiation" | "won" | "lost";
export type PropertyStatus = "draft" | "available" | "reserved" | "under_contract" | "inactive";
