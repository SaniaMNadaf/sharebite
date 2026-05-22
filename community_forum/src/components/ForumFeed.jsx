import React from 'react';
import PostCard from './PostCard';

export default function ForumFeed({ posts }) {
  return (
    <div className="space-y-4 pb-6">
      {posts.map((post) => (
        <PostCard key={post.id} post={post} />
      ))}
    </div>
  );
}
