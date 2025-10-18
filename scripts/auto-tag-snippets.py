#!/usr/bin/env python3
"""
Auto-tag all snippets using pattern matching and AI
This is a Phase 1A quick win implementation
"""

import json
import re
import sys
from typing import List, Set
import psycopg2
from collections import Counter

# Database connection
DB_CONFIG = {
    'host': 'localhost',
    'port': 5433,
    'database': 'snipperdoodle',
    'user': 'snipper',
    'password': 'snipperpass'
}

class SnippetTagger:
    """Automatically tag SQL snippets with relevant metadata"""
    
    def __init__(self):
        self.conn = psycopg2.connect(**DB_CONFIG)
        self.cursor = self.conn.cursor()
        
    def extract_tags(self, content: str, category: str = None) -> List[str]:
        """Extract tags from SQL content using pattern matching"""
        tags = set()
        content_upper = content.upper()
        
        # Technical patterns
        if 'ROW_NUMBER()' in content_upper or 'RANK()' in content_upper or 'DENSE_RANK()' in content_upper:
            tags.add('window-function')
        
        if 'WITH ' in content_upper and 'AS (' in content_upper:
            tags.add('cte')
            tags.add('common-table-expression')
        
        if 'FOR XML PATH' in content_upper:
            tags.add('string-concatenation')
            tags.add('xml')
        
        if re.search(r'\bJOIN\b', content_upper):
            tags.add('join')
            if 'LEFT JOIN' in content_upper or 'LEFT OUTER JOIN' in content_upper:
                tags.add('left-join')
            if 'INNER JOIN' in content_upper:
                tags.add('inner-join')
        
        if re.search(r'\bGROUP BY\b', content_upper):
            tags.add('aggregation')
            tags.add('group-by')
        
        if re.search(r'\bORDER BY\b', content_upper):
            tags.add('sorting')
        
        if 'PARTITION BY' in content_upper:
            tags.add('partitioning')
        
        # Subquery detection
        if content.count('SELECT') > 1:
            tags.add('subquery')
        
        # Functions
        if 'COALESCE' in content_upper:
            tags.add('null-handling')
        
        if 'CASE WHEN' in content_upper:
            tags.add('conditional-logic')
        
        if 'DATEDIFF' in content_upper or 'DATEADD' in content_upper or 'DATEPART' in content_upper:
            tags.add('date-manipulation')
        
        if 'CAST(' in content_upper or 'CONVERT(' in content_upper:
            tags.add('type-conversion')
        
        if 'STUFF(' in content_upper or 'SUBSTRING(' in content_upper or 'LEFT(' in content_upper:
            tags.add('string-manipulation')
        
        # Business domain (Epic/Clarity specific)
        if 'PAT_ENC' in content_upper or 'PATIENT' in content_upper:
            tags.add('patient-data')
        
        if 'ORDER_MED' in content_upper or 'MEDICATION' in content_upper:
            tags.add('medication-orders')
        
        if 'EMERGENCY_DEPARTMENT' in content_upper or '_ED_' in content_upper:
            tags.add('emergency-department')
        
        if 'CLARITY' in content_upper:
            tags.add('epic-clarity')
        
        if 'DIAGNOSIS' in content_upper or 'ICD' in content_upper:
            tags.add('diagnosis')
        
        if 'PROCEDURE' in content_upper or 'CPT' in content_upper:
            tags.add('procedures')
        
        # Data operations
        if re.search(r'\bINSERT\b', content_upper):
            tags.add('insert')
            tags.add('data-modification')
        
        if re.search(r'\bUPDATE\b', content_upper):
            tags.add('update')
            tags.add('data-modification')
        
        if re.search(r'\bDELETE\b', content_upper):
            tags.add('delete')
            tags.add('data-modification')
        
        # Complexity indicators
        complexity_score = 0
        if 'window-function' in tags:
            complexity_score += 2
        if 'cte' in tags:
            complexity_score += 2
        if 'subquery' in tags:
            complexity_score += 1
        if 'join' in tags:
            complexity_score += 1
        if len(tags) > 5:
            complexity_score += 1
        
        if complexity_score >= 4:
            tags.add('advanced')
        elif complexity_score >= 2:
            tags.add('intermediate')
        else:
            tags.add('simple')
        
        # Add category as tag
        if category:
            tags.add(category)
        
        return sorted(list(tags))
    
    def update_snippet_tags(self, snippet_id: str, tags: List[str]):
        """Update snippet with extracted tags"""
        # Store tags in aiAnalysis JSONB field
        ai_analysis = json.dumps({"auto_tags": tags})
        
        self.cursor.execute("""
            UPDATE snippets 
            SET "aiAnalysis" = %s::jsonb
            WHERE id = %s
        """, (ai_analysis, snippet_id))
        self.conn.commit()
    
    def tag_all_snippets(self):
        """Tag all snippets in the database"""
        print("🏷️  Auto-Tagging Snippets")
        print("=" * 80)
        
        # Get all snippets
        self.cursor.execute("""
            SELECT id, content, purpose 
            FROM snippets
        """)
        snippets = self.cursor.fetchall()
        
        print(f"📊 Found {len(snippets)} snippets to tag\n")
        
        tag_counter = Counter()
        
        for i, (snippet_id, content, category) in enumerate(snippets, 1):
            # Extract tags
            tags = self.extract_tags(content, category)
            
            # Update database
            self.update_snippet_tags(snippet_id, tags)
            
            # Track tag frequency
            tag_counter.update(tags)
            
            # Progress
            if i % 20 == 0:
                print(f"✅ Tagged {i}/{len(snippets)} snippets...")
        
        print(f"\n✅ Tagged all {len(snippets)} snippets!")
        print("\n" + "=" * 80)
        print("📊 TAG STATISTICS")
        print("=" * 80)
        
        # Show top tags
        print("\nTop 20 Most Common Tags:")
        for tag, count in tag_counter.most_common(20):
            percentage = (count / len(snippets)) * 100
            print(f"  {tag:30s} {count:3d} snippets ({percentage:5.1f}%)")
        
        print(f"\n📈 Total unique tags: {len(tag_counter)}")
        print(f"📊 Average tags per snippet: {sum(tag_counter.values()) / len(snippets):.1f}")
    
    def show_sample_tags(self, limit=5):
        """Show sample tagged snippets"""
        print("\n" + "=" * 80)
        print("📋 SAMPLE TAGGED SNIPPETS")
        print("=" * 80)
        
        self.cursor.execute("""
            SELECT id, title, "aiAnalysis"
            FROM snippets
            WHERE "aiAnalysis" IS NOT NULL
            LIMIT %s
        """, (limit,))
        
        for snippet_id, title, ai_analysis in self.cursor.fetchall():
            tags = ai_analysis.get('auto_tags', []) if ai_analysis else []
            print(f"\n📄 {title[:60]}")
            print(f"   ID: {snippet_id}")
            print(f"   Tags: {', '.join(tags)}")
    
    def close(self):
        """Close database connection"""
        self.cursor.close()
        self.conn.close()


def main():
    print("\n" + "🤖 SNIPPERDOODLE AUTO-TAGGER".center(80))
    print("=" * 80)
    print("Phase 1A: Quick Win - Automatic Tag Generation")
    print("=" * 80 + "\n")
    
    tagger = SnippetTagger()
    
    try:
        # Tag all snippets
        tagger.tag_all_snippets()
        
        # Show samples
        tagger.show_sample_tags(5)
        
        print("\n" + "=" * 80)
        print("✅ AUTO-TAGGING COMPLETE!")
        print("=" * 80)
        print("\nNext steps:")
        print("  1. Test search with tags: curl 'http://localhost:3000/api/snippets?searchTerm=window-function'")
        print("  2. View tagged snippets in browser: http://localhost:3000/app/library")
        print("  3. Proceed to Phase 1B: Enhanced explanations")
        print()
        
    except Exception as e:
        print(f"\n❌ Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
    finally:
        tagger.close()


if __name__ == "__main__":
    main()
