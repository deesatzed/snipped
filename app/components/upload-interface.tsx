'use client';

import { useState } from 'react';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';

export default function UploadInterface() {
  const [isDragOver, setIsDragOver] = useState(false);
  const [isUploading, setIsUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const handleFileSelect = async (files: FileList | null) => {
    if (!files || files.length === 0) return;

    setIsUploading(true);
    setError(null);
    setSuccess(null);

    try {
      const formData = new FormData();
      formData.append('file', files[0]);

      const response = await fetch('/api/upload', {
        method: 'POST',
        body: formData,
      });

      if (!response.ok) {
        const data = await response.json();
        throw new Error(data.error || 'Upload failed');
      }

      const data = await response.json();
      setSuccess(`✅ Successfully uploaded! Created ${data.createdCount || 0} snippets.`);
      
      // Reload after 2 seconds to show new snippets
      setTimeout(() => {
        window.location.href = '/app/library';
      }, 2000);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Upload failed');
      console.error('Upload error:', err);
    } finally {
      setIsUploading(false);
    }
  };

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    setIsDragOver(false);
    handleFileSelect(e.dataTransfer.files);
  };

  const handleDragOver = (e: React.DragEvent) => {
    e.preventDefault();
    setIsDragOver(true);
  };

  const handleDragLeave = (e: React.DragEvent) => {
    e.preventDefault();
    setIsDragOver(false);
  };

  return (
    <div className="space-y-6">
      {/* Success Message */}
      {success && (
        <Card className="p-4 bg-green-50 border-green-200">
          <p className="text-green-800 font-medium">{success}</p>
          <p className="text-green-600 text-sm mt-1">Redirecting to library...</p>
        </Card>
      )}

      {/* Error Message */}
      {error && (
        <Card className="p-4 bg-red-50 border-red-200">
          <p className="text-red-800 font-medium">Error</p>
          <p className="text-red-600 text-sm mt-1">{error}</p>
        </Card>
      )}

      {/* Upload Area */}
      <div
        onDrop={handleDrop}
        onDragOver={handleDragOver}
        onDragLeave={handleDragLeave}
        className={`border-2 border-dashed rounded-lg p-12 text-center transition-all ${
          isDragOver
            ? 'border-blue-400 bg-blue-50'
            : 'border-gray-300 hover:border-gray-400 bg-white'
        } ${isUploading ? 'opacity-50 pointer-events-none' : ''}`}
      >
        <div className="space-y-4">
          {/* Icon */}
          <div className="text-6xl">
            {isUploading ? '⏳' : '📁'}
          </div>

          {/* Text */}
          <div>
            <p className="text-lg font-medium text-gray-900">
              {isUploading
                ? 'Uploading and processing...'
                : isDragOver
                ? 'Drop your file here'
                : 'Drag and drop your SQL file here'}
            </p>
            <p className="text-sm text-gray-500 mt-2">
              or click the button below to browse
            </p>
          </div>

          {/* Supported formats */}
          <div className="text-xs text-gray-400">
            Supported: .sql, .txt (Max 100MB)
          </div>
        </div>
      </div>

      {/* File Input */}
      <input
        type="file"
        id="file-input"
        accept=".sql,.txt"
        onChange={(e) => handleFileSelect(e.target.files)}
        className="hidden"
        disabled={isUploading}
      />

      {/* Browse Button */}
      <div className="text-center">
        <Button
          onClick={() => document.getElementById('file-input')?.click()}
          disabled={isUploading}
          className="px-8 py-3"
        >
          {isUploading ? '⏳ Processing...' : '📤 Browse Files'}
        </Button>
      </div>

      {/* Info Card */}
      <Card className="p-4 bg-blue-50 border-blue-200">
        <h3 className="font-semibold text-blue-900 mb-2">What happens after upload?</h3>
        <ul className="text-sm text-blue-800 space-y-1 list-disc list-inside">
          <li>Your SQL file will be automatically parsed into individual snippets</li>
          <li>Each snippet will be validated and categorized</li>
          <li>Invalid snippets will be repaired when possible</li>
          <li>You'll be redirected to the library to view your snippets</li>
        </ul>
      </Card>
    </div>
  );
}
