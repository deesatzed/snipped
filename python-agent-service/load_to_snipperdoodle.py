#!/usr/bin/env python3
"""
Load processed snippets from JSON into Snipperdoodle database.
This script reads the processed_snippets.json file and inserts snippets into the Prisma database.
"""

import json
import sys
import os
from typing import List, Dict, Any
import requests
from pathlib import Path

# Configuration
SNIPPERDOODLE_API_URL = os.getenv('SNIPPERDOODLE_API_URL', 'http://localhost:3000/api')
PROCESSED_SNIPPETS_FILE = 'processed_snippets.json'


class SnipperdoodleLoader:
    """Loads processed snippets into Snipperdoodle."""
    
    def __init__(self, api_url: str = SNIPPERDOODLE_API_URL):
        self.api_url = api_url
        self.session = requests.Session()
        self.stats = {
            'total': 0,
            'loaded': 0,
            'skipped': 0,
            'errors': 0
        }
    
    def load_from_json(self, filepath: str) -> Dict[str, Any]:
        """Load snippets from JSON file."""
        print(f"\n{'='*80}")
        print("LOADING SNIPPETS INTO SNIPPERDOODLE")
        print(f"{'='*80}\n")
        
        if not os.path.exists(filepath):
            print(f"❌ File not found: {filepath}")
            return self.stats
        
        print(f"📂 Reading: {filepath}")
        
        try:
            with open(filepath, 'r') as f:
                data = json.load(f)
        except json.JSONDecodeError as e:
            print(f"❌ Invalid JSON: {e}")
            return self.stats
        
        # Extract snippets from response format
        if isinstance(data, dict) and 'snippets' in data:
            snippets = data['snippets']
            print(f"📊 Found {len(snippets)} snippets in response format")
        elif isinstance(data, list):
            snippets = data
            print(f"📊 Found {len(snippets)} snippets in array format")
        else:
            print(f"❌ Unexpected JSON format")
            return self.stats
        
        # Load each snippet
        print(f"\n{'─'*80}")
        print("LOADING SNIPPETS")
        print(f"{'─'*80}\n")
        
        for i, snippet in enumerate(snippets, 1):
            self.load_snippet(snippet, i, len(snippets))
        
        # Print summary
        self._print_summary()
        
        return self.stats
    
    def load_snippet(self, snippet: Dict[str, Any], index: int, total: int):
        """Load a single snippet into Snipperdoodle."""
        self.stats['total'] += 1
        
        # Skip invalid snippets
        if not snippet.get('is_valid') and snippet.get('status') == 'invalid':
            self.stats['skipped'] += 1
            status = "⏭️  SKIPPED (invalid)"
            print(f"[{index:3d}/{total}] {status:30s} | {snippet.get('category', 'unknown'):15s}")
            return
        
        try:
            # Prepare payload
            payload = {
                'code': snippet.get('original_code', ''),
                'language': snippet.get('language', 'sql'),
                'category': snippet.get('category', 'general'),
                'tags': snippet.get('tags', []),
                'explanation': snippet.get('explanation', ''),
                'source_file': snippet.get('source_file', ''),
                'hash': snippet.get('hash', ''),
                'is_valid': snippet.get('is_valid', False),
                'status': snippet.get('status', 'valid'),
                'confidence': snippet.get('confidence', 1.0),
                'repairs_applied': snippet.get('repairs_applied', [])
            }
            
            # Send to API
            response = self.session.post(
                f"{self.api_url}/snippets",
                json=payload,
                timeout=10
            )
            
            if response.status_code in [200, 201]:
                self.stats['loaded'] += 1
                status = "✅ LOADED"
                confidence_str = f"({payload['confidence']:.1%})" if payload['confidence'] < 1.0 else ""
                print(f"[{index:3d}/{total}] {status:30s} | {payload['category']:15s} {confidence_str}")
            else:
                self.stats['errors'] += 1
                status = f"❌ ERROR ({response.status_code})"
                print(f"[{index:3d}/{total}] {status:30s} | {snippet.get('category', 'unknown'):15s}")
                print(f"       Response: {response.text[:100]}")
        
        except requests.exceptions.ConnectionError:
            self.stats['errors'] += 1
            status = "❌ CONNECTION ERROR"
            print(f"[{index:3d}/{total}] {status:30s} | {snippet.get('category', 'unknown'):15s}")
            print(f"       Cannot connect to {self.api_url}")
        
        except Exception as e:
            self.stats['errors'] += 1
            status = "❌ ERROR"
            print(f"[{index:3d}/{total}] {status:30s} | {snippet.get('category', 'unknown'):15s}")
            print(f"       {str(e)[:100]}")
    
    def _print_summary(self):
        """Print loading summary."""
        print(f"\n{'='*80}")
        print("LOADING SUMMARY")
        print(f"{'='*80}\n")
        
        print(f"Total Snippets:    {self.stats['total']:4d}")
        print(f"Loaded:            {self.stats['loaded']:4d} ✅")
        print(f"Skipped:           {self.stats['skipped']:4d} ⏭️")
        print(f"Errors:            {self.stats['errors']:4d} ❌")
        
        if self.stats['total'] > 0:
            success_rate = (self.stats['loaded'] / self.stats['total']) * 100
            print(f"\nSuccess Rate:      {success_rate:5.1f}%")
        
        print(f"\n{'='*80}\n")
    
    def verify_connection(self) -> bool:
        """Verify connection to Snipperdoodle API."""
        print(f"🔍 Verifying connection to {self.api_url}...")
        
        try:
            response = self.session.get(f"{self.api_url}/health", timeout=5)
            if response.status_code == 200:
                print("✅ Connection successful\n")
                return True
            else:
                print(f"❌ API returned status {response.status_code}\n")
                return False
        except requests.exceptions.ConnectionError:
            print(f"❌ Cannot connect to {self.api_url}")
            print("   Make sure Snipperdoodle is running: docker-compose up\n")
            return False
        except Exception as e:
            print(f"❌ Error: {e}\n")
            return False


def main():
    """Main entry point."""
    import argparse
    
    parser = argparse.ArgumentParser(
        description='Load processed snippets into Snipperdoodle'
    )
    parser.add_argument(
        '--file',
        default=PROCESSED_SNIPPETS_FILE,
        help=f'Path to processed snippets JSON (default: {PROCESSED_SNIPPETS_FILE})'
    )
    parser.add_argument(
        '--api-url',
        default=SNIPPERDOODLE_API_URL,
        help=f'Snipperdoodle API URL (default: {SNIPPERDOODLE_API_URL})'
    )
    parser.add_argument(
        '--skip-verify',
        action='store_true',
        help='Skip connection verification'
    )
    
    args = parser.parse_args()
    
    # Initialize loader
    loader = SnipperdoodleLoader(api_url=args.api_url)
    
    # Verify connection
    if not args.skip_verify:
        if not loader.verify_connection():
            print("⚠️  Connection verification failed")
            print("   Try: docker-compose up")
            sys.exit(1)
    
    # Load snippets
    stats = loader.load_from_json(args.file)
    
    # Exit with appropriate code
    if stats['errors'] > 0:
        sys.exit(1)
    else:
        sys.exit(0)


if __name__ == '__main__':
    main()
