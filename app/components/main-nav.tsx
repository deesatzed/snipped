'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Database, Upload, Search, BarChart3, Settings, Users, Home } from 'lucide-react';

const navItems = [
  { href: '/app', label: 'Home', icon: Home },
  { href: '/app/upload', label: 'Upload', icon: Upload },
  { href: '/app/library', label: 'Library', icon: Search },
  { href: '/app/categories', label: 'Categories', icon: BarChart3 },
  { href: '/app/analytics', label: 'Analytics', icon: BarChart3 },
  { href: '/app/community', label: 'Community', icon: Users },
  { href: '/app/settings', label: 'Settings', icon: Settings },
];

export default function MainNav() {
  const pathname = usePathname();

  return (
    <nav className="bg-white border-b shadow-sm">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex h-16 items-center justify-between">
          {/* Logo and Brand */}
          <Link href="/app" className="flex items-center gap-2 font-bold text-lg hover:text-blue-600 transition-colors">
            <span className="text-2xl">🍪</span>
            <span className="hidden sm:inline">Snipperdoodle</span>
          </Link>

          {/* Desktop Navigation */}
          <div className="hidden md:flex gap-1">
            {navItems.map(({ href, label, icon: Icon }) => {
              const isActive = pathname === href || pathname?.startsWith(href + '/');
              return (
                <Link
                  key={href}
                  href={href}
                  className={`px-3 py-2 rounded-md text-sm font-medium flex items-center gap-2 transition-colors ${
                    isActive
                      ? 'bg-blue-100 text-blue-700'
                      : 'text-gray-600 hover:text-gray-900 hover:bg-gray-50'
                  }`}
                >
                  <Icon className="w-4 h-4" />
                  {label}
                </Link>
              );
            })}
          </div>

          {/* Mobile menu button */}
          <button className="md:hidden p-2 rounded-md text-gray-600 hover:text-gray-900 hover:bg-gray-50">
            <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 6h16M4 12h16M4 18h16" />
            </svg>
          </button>
        </div>
      </div>

      {/* Mobile Navigation (hidden by default, would need state management to toggle) */}
      <div className="md:hidden hidden border-t">
        <div className="px-2 pt-2 pb-3 space-y-1">
          {navItems.map(({ href, label, icon: Icon }) => {
            const isActive = pathname === href;
            return (
              <Link
                key={href}
                href={href}
                className={`flex items-center gap-2 px-3 py-2 rounded-md text-base font-medium ${
                  isActive
                    ? 'bg-blue-100 text-blue-700'
                    : 'text-gray-600 hover:text-gray-900 hover:bg-gray-50'
                }`}
              >
                <Icon className="w-5 h-5" />
                {label}
              </Link>
            );
          })}
        </div>
      </div>
    </nav>
  );
}
