import React from 'react';

export default function PostCard({ post }) {
  return (
    <article className="overflow-hidden rounded-[28px] border border-slate-200 bg-white p-4 shadow-sm">
      <div className="flex items-start gap-3">
        <img
          src={post.avatar}
          alt={`${post.name} avatar`}
          className="h-12 w-12 rounded-2xl object-cover"
        />
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-2">
            <h3 className="truncate text-sm font-semibold text-slate-900">{post.name}</h3>
            <span className="rounded-full bg-slate-100 px-2 py-1 text-[11px] font-semibold uppercase tracking-[0.1em] text-slate-600">
              {post.role}
            </span>
          </div>
          <p className="mt-1 text-xs text-slate-500">
            {post.location} · {post.time}
          </p>
        </div>
      </div>

      <div className="mt-4 space-y-3 text-sm leading-6 text-slate-700">
        <p>{post.content}</p>
      </div>

      {post.image && (
        <div className="mt-4 overflow-hidden rounded-[24px] border border-slate-200 bg-slate-100">
          <img src={post.image} alt="Post preview" className="h-56 w-full object-cover" />
        </div>
      )}

      <div className="mt-4 flex flex-wrap gap-2">
        {post.tags.map((tag) => (
          <span
            key={tag}
            className="rounded-full border border-slate-200 bg-slate-100 px-3 py-1 text-xs font-medium text-slate-600"
          >
            #{tag}
          </span>
        ))}
      </div>

      <div className="mt-4 flex items-center justify-between text-sm text-slate-500">
        <button className="inline-flex items-center gap-2 rounded-2xl px-3 py-2 transition hover:bg-slate-100">
          <span className="text-slate-600">💬</span>
          <span>{post.comments} Comments</span>
        </button>

        <button className="inline-flex items-center gap-2 rounded-2xl px-3 py-2 transition hover:bg-slate-100">
          <span className="text-slate-600">❤️</span>
          <span>{post.likes} Likes</span>
        </button>
      </div>
    </article>
  );
}
