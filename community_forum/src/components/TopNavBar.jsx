import React from 'react';

export default function TopNavBar() {
  return (
    <header className="sticky top-0 z-20 border-b border-slate-200 bg-white/95 px-4 py-4 backdrop-blur-sm">
      <div className="flex items-center justify-between gap-4">
        <div>
          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Forum</p>
          <h2 className="mt-1 text-xl font-semibold text-slate-900">Community</h2>
        </div>
        <button className="rounded-2xl border border-slate-200 bg-slate-100 px-4 py-2 text-sm font-semibold text-slate-700 transition hover:bg-slate-200">
          View FAQs
        </button>
      </div>
    </header>
  );
}
