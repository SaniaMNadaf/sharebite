import React from 'react';
import TopNavBar from './components/TopNavBar';
import ForumFeed from './components/ForumFeed';
import BottomNavBar from './components/BottomNavBar';

const samplePosts = [
  {
    id: '1',
    name: 'Maya R.',
    role: 'Volunteer',
    location: 'Bangalore',
    avatar: 'https://i.pravatar.cc/100?img=12',
    time: '2h ago',
    content:
      'Just dropped a fresh batch of meals at the North Shelter. Volunteers welcome to collect from 5–7PM. Please bring your own containers if possible.',
    image:
      'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
    tags: ['Food Rescue', 'Volunteer', 'Urgent'],
    comments: 14,
    likes: 68,
  },
  {
    id: '2',
    name: 'Arjun K.',
    role: 'NGO Organizer',
    location: 'Mysore',
    avatar: 'https://i.pravatar.cc/100?img=32',
    time: '4h ago',
    content:
      'We have a community drive this Sunday and need help with distribution at the market area. Please comment if you can join.',
    tags: ['Events', 'Logistics'],
    comments: 9,
    likes: 37,
  },
  {
    id: '3',
    name: 'Nisha P.',
    role: 'Restaurant Partner',
    location: 'Yeshwantpur',
    avatar: 'https://i.pravatar.cc/100?img=45',
    time: 'Yesterday',
    content:
      'Extra rice packets and fruit boxes are ready for pickup. DM for coordination and I can reserve packages for your team.',
    image:
      'https://images.unsplash.com/photo-1511689985-3c1d3f181f8e?auto=format&fit=crop&w=1200&q=80',
    tags: ['Donations', 'Pickup'],
    comments: 22,
    likes: 84,
  },
];

export default function App() {
  return (
    <div className="min-h-screen bg-slate-50 text-slate-900">
      <div className="mx-auto max-w-md px-4 pb-28">
        <TopNavBar />

        <section className="mt-5 rounded-[28px] border border-slate-200 bg-white p-4 shadow-soft">
          <div className="flex items-center justify-between gap-3">
            <div>
              <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Activity</p>
              <h1 className="mt-2 text-2xl font-semibold text-slate-900">Community Feed</h1>
            </div>
            <span className="rounded-2xl bg-slate-100 px-3 py-2 text-sm font-semibold text-slate-700">
              12 new posts
            </span>
          </div>

          <div className="mt-4 flex flex-wrap gap-2">
            {['Food Rescue', 'Volunteer', 'Events', 'Pickup', 'Donations'].map((tag) => (
              <span
                key={tag}
                className="rounded-full border border-slate-200 bg-slate-100 px-3 py-1 text-xs font-medium text-slate-600"
              >
                {tag}
              </span>
            ))}
          </div>
        </section>

        <main className="mt-5">
          <ForumFeed posts={samplePosts} />
        </main>
      </div>

      <BottomNavBar />
    </div>
  );
}
