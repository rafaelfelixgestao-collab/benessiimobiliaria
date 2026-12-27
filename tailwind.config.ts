import type { Config } from "tailwindcss";
const config: Config = {
  content: ["./src/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: { extend: { colors: { benessi: { ink: "#173A35", forest: "#28584D", sage: "#A8B9A1", sand: "#F4F1E9", gold: "#C6A66B" } }, boxShadow: { soft: "0 12px 40px rgba(23,58,53,.07)" } } },
  plugins: []
};
export default config;