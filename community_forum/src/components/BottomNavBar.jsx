import React from 'react';

export default function BottomNavBar() {
  const navItems = [
    { label: 'Home', icon: 'M3 9.5L12 3L21 9.5V20C21 20.55 20.55 21 20 21H15C14.45 21 14 20.55 14 20V15C14 14.45 13.55 14 13 14H11C10.45 14 10 14.45 10 15V20C10 20.55 9.55 21 9 21H4C3.45 21 3 20.55 3 20V9.5Z' },
    { label: 'Search', icon: 'M11 19C15.4183 19 19 15.4183 19 11C19 6.5817 15.4183 3 11 3C6.5817 3 3 6.5817 3 11C3 15.4183 6.5817 19 11 19Z' },
    { label: 'Community', icon: 'M7 12C8.65685 12 10 10.6569 10 9C10 7.34315 8.65685 6 7 6C5.34315 6 4 7.34315 4 9C4 10.6569 5.34315 12 7 12Z' },
    { label: 'Messages', icon: 'M4 4H20V16H5.2L4 17.2V4Z' },
  ];

  return (
    <nav className="fixed bottom-0 left-0 right-0 z-30 border-t border-slate-200 bg-white/95 py-3 backdrop-blur-sm">
      <div className="mx-auto flex max-w-md items-center justify-between px-6">
        {navItems.map((item, index) => (
          <button key={item.label} className="flex flex-col items-center gap-1 text-slate-600 transition hover:text-slate-900">
            <svg className="h-6 w-6" viewBox="0 0 24 24" fill="none">
              <path d={item.icon} stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
            </svg>
            <span className="text-[11px]">{item.label}</span>
          </button>
        ))}
      </div>
    </nav>
  );
}
