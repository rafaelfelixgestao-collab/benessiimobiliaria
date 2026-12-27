import { ArrowUpRight, Building2, Handshake, KeyRound, Users, Wallet, Plus, Search, Bell, ChevronDown, LayoutDashboard, KanbanSquare, FileText, ChartNoAxesCombined } from "lucide-react";

const metrics = [
  { label: "Imóveis na carteira", value: "128", note: "+8,2% neste mês", icon: Building2 },
  { label: "Contratos ativos", value: "64", note: "52 locações · 12 vendas", icon: FileText },
  { label: "Leads em andamento", value: "37", note: "11 com próxima ação hoje", icon: Users },
  { label: "Receita prevista", value: "R$ 18.450", note: "Competência do mês", icon: Wallet }
];
const pipeline = [
  { name: "Novo contato", count: 12, color: "bg-slate-300" },
  { name: "Qualificação", count: 8, color: "bg-blue-300" },
  { name: "Visita agendada", count: 6, color: "bg-amber-300" },
  { name: "Proposta", count: 5, color: "bg-violet-300" },
  { name: "Fechamento", count: 3, color: "bg-emerald-400" }
];
const activities = [
  ["09:42", "Visita confirmada", "Apartamento · Vila São Francisco", "Locação"],
  ["10:15", "Nova oportunidade", "Captação · Casa em condomínio", "Compra e venda"],
  ["11:30", "Documento pendente", "Contrato · Unidade 024", "Locação"],
  ["14:00", "Retorno programado", "Lead · Interesse em apartamento", "Compra e venda"]
];
export default function Home() {
  return <main className="min-h-screen md:flex">
    <aside className="hidden w-64 shrink-0 flex-col bg-[#173A35] px-5 py-7 text-white md:flex">
      <div className="mb-10 flex items-center gap-3"><div className="grid h-10 w-10 place-items-center rounded-xl bg-white/10 text-[#D8C49A]"><Building2 size={22}/></div><div><div className="text-lg font-semibold tracking-wide">BENESSI</div><div className="text-[10px] uppercase tracking-[.24em] text-white/60">Imobiliária</div></div></div>
      <div className="mb-3 px-3 text-[10px] font-semibold uppercase tracking-[.2em] text-white/40">Workspace</div>
      <nav className="space-y-1 text-sm">
        <a className="flex items-center gap-3 rounded-xl bg-white/12 px-3 py-3 text-white"><LayoutDashboard size={17}/> Visão geral</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><Users size={17}/> CRM</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><KanbanSquare size={17}/> Pipeline Kanban</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><Building2 size={17}/> Imóveis</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><KeyRound size={17}/> Locações</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><Handshake size={17}/> Compra e venda</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><Wallet size={17}/> Financeiro</a>
        <a className="flex items-center gap-3 rounded-xl px-3 py-3 text-white/70 hover:bg-white/10"><ChartNoAxesCombined size={17}/> Relatórios e DRE</a>
      </nav>
      <div className="mt-auto rounded-2xl border border-white/10 bg-white/5 p-4"><div className="text-xs font-medium">Estrutura organizada.</div><p className="mt-1 text-xs leading-5 text-white/55">Duas unidades de negócio, uma visão integrada.</p></div>
    </aside>
    <section className="min-w-0 flex-1 px-5 py-6 md:px-9 md:py-8">
      <header className="mb-8 flex flex-wrap items-center justify-between gap-4">
        <div><div className="text-xs font-medium uppercase tracking-[.18em] text-[#82918A]">Benessi / Workspace</div><h1 className="mt-2 text-2xl font-semibold tracking-tight text-[#173A35] md:text-3xl">Visão geral</h1><p className="mt-1 text-sm text-slate-500">Acompanhe a operação imobiliária em um só lugar.</p></div>
        <div className="flex items-center gap-2"><button className="rounded-xl border border-slate-200 bg-white p-2.5 text-slate-500"><Search size={18}/></button><button className="rounded-xl border border-slate-200 bg-white p-2.5 text-slate-500"><Bell size={18}/></button><button className="flex items-center gap-2 rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm font-medium">Equipe <ChevronDown size={15}/></button></div>
      </header>
      <div className="mb-6 flex flex-wrap items-center justify-between gap-3"><div><h2 className="font-semibold">Indicadores da operação</h2><p className="mt-1 text-xs text-slate-500">Dados demonstrativos · visão consolidada</p></div><button className="flex items-center gap-2 rounded-xl bg-[#28584D] px-4 py-2.5 text-sm font-medium text-white shadow-soft"><Plus size={16}/> Novo cadastro</button></div>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">{metrics.map((m) => <div key={m.label} className="rounded-2xl border border-slate-100 bg-white p-5 shadow-soft"><div className="flex items-center justify-between text-sm text-slate-500"><span>{m.label}</span><m.icon size={18} className="text-[#789287]"/></div><div className="mt-4 text-2xl font-semibold tracking-tight">{m.value}</div><div className="mt-2 text-xs text-[#62816F]">{m.note}</div></div>)}</div>
      <div className="mt-6 grid gap-5 xl:grid-cols-[1.4fr_1fr]">
        <div className="rounded-2xl border border-slate-100 bg-white p-5 shadow-soft"><div className="flex items-start justify-between"><div><h3 className="font-semibold">Pipeline comercial</h3><p className="mt-1 text-xs text-slate-500">Oportunidades por etapa · CRM</p></div><button className="text-xs font-medium text-[#527568]">Abrir Kanban <ArrowUpRight size={13} className="inline"/></button></div><div className="mt-7 flex h-3 overflow-hidden rounded-full bg-slate-100">{pipeline.map(p => <div key={p.name} className={p.color} style={{width: `${p.count/34*100}%`}}/>)}</div><div className="mt-6 grid grid-cols-2 gap-4 sm:grid-cols-5">{pipeline.map(p => <div key={p.name}><div className="flex items-center gap-2"><span className={`h-2 w-2 rounded-full ${p.color}`}/><span className="text-[11px] text-slate-500">{p.name}</span></div><div className="mt-2 text-xl font-semibold">{p.count}</div></div>)}</div></div>
        <div className="rounded-2xl border border-slate-100 bg-white p-5 shadow-soft"><div className="flex items-center justify-between"><div><h3 className="font-semibold">Unidades de negócio</h3><p className="mt-1 text-xs text-slate-500">Operação segmentada</p></div><span className="rounded-full bg-[#EDF3EF] px-2.5 py-1 text-[10px] font-medium text-[#426B58]">Integradas</span></div><div className="mt-5 space-y-4"><div className="rounded-xl bg-[#F5F7F4] p-4"><div className="flex items-center gap-2 text-sm font-medium"><KeyRound size={16} className="text-[#6B8B7B]"/> Administração de locações</div><div className="mt-2 flex items-end justify-between"><span className="text-xs text-slate-500">Carteira ativa</span><b className="text-lg">52 imóveis</b></div></div><div className="rounded-xl bg-[#F5F7F4] p-4"><div className="flex items-center gap-2 text-sm font-medium"><Handshake size={16} className="text-[#6B8B7B}"/> Intermediação de compra e venda</div><div className="mt-2 flex items-end justify-between"><span className="text-xs text-slate-500">Oportunidades ativas</span><b className="text-lg">23 negócios</b></div></div></div></div>
      </div>
      <div className="mt-6 rounded-2xl border border-slate-100 bg-white p-5 shadow-soft"><div className="mb-5 flex items-center justify-between"><div><h3 className="font-semibold">Agenda e atividades</h3><p className="mt-1 text-xs text-slate-500">Próximos eventos da equipe</p></div><button className="text-xs font-medium text-[#527568]">Ver agenda <ArrowUpRight size={13} className="inline"/></button></div><div className="divide-y divide-slate-100">{activities.map(a => <div key={a[0]+a[1]} className="flex flex-wrap items-center gap-3 py-3"><span className="w-12 text-xs font-medium tabular-nums text-slate-400">{a[0]}</span><div className="min-w-0 flex-1"><div className="text-sm font-medium">{a[1]}</div><div className="mt-0.5 text-xs text-slate-500">{a[2]}</div></div><span className="rounded-full bg-[#F3F5F2] px-3 py-1 text-[10px] text-slate-600">{a[3]}</span></div>)}</div></div>
      <footer className="py-7 text-center text-[11px] text-slate-400">BENESSI IMOBILIÁRIA · PLATAFORMA DE GESTÃO · AMBIENTE INICIAL</footer>
    </section>
  </main>;
}