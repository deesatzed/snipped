#!/usr/bin/env python3
"""
Script to process sqlSamples.sql and display results.
"""
import json
from snippet_agents import SnippetProcessingOrchestrator

def main():
    print("\n" + "="*80)
    print("SNIPPERDOODLE AGENT PIPELINE - PROCESSING sqlSamples.sql")
    print("="*80 + "\n")
    
    # Initialize orchestrator
    orchestrator = SnippetProcessingOrchestrator()
    
    # Process the file
    file_path = "/Volumes/WS4TB/snipperdoodle/sqlSamples.sql"
    print(f"Processing: {file_path}\n")
    
    results = orchestrator.process_file(file_path)
    
    # Get summary
    summary = orchestrator.get_results_summary()
    
    # Display summary
    print("\n" + "="*80)
    print("PROCESSING SUMMARY")
    print("="*80)
    print(f"Total Snippets Extracted:  {summary['total_snippets']}")
    print(f"Valid Snippets:            {summary['valid_snippets']}")
    print(f"Invalid Snippets:          {summary['invalid_snippets']}")
    print(f"\nCategories Found:")
    for category, count in sorted(summary['categories'].items(), key=lambda x: x[1], reverse=True):
        print(f"  - {category:25s}: {count:3d} snippets")
    
    # Display first 10 snippets
    print("\n" + "="*80)
    print(f"FIRST 10 PROCESSED SNIPPETS (out of {len(results)})")
    print("="*80 + "\n")
    
    for i, snippet in enumerate(results[:10], 1):
        print(f"\n{'─'*80}")
        print(f"SNIPPET #{i}")
        print(f"{'─'*80}")
        print(f"Category:     {snippet.category}")
        print(f"Valid:        {'✓ Yes' if snippet.is_valid else '✗ No'}")
        print(f"Language:     {snippet.language}")
        print(f"Explanation:  {snippet.explanation}")
        print(f"Tags:         {', '.join(snippet.tags) if snippet.tags else 'None'}")
        print(f"Hash:         {snippet.hash[:16]}...")
        print(f"\nCode Preview:")
        code_lines = snippet.original_code.split('\n')
        for line in code_lines[:5]:
            if line.strip():
                print(f"  {line[:75]}")
        if len(code_lines) > 5:
            print(f"  ... ({len(code_lines) - 5} more lines)")
    
    # Display category breakdown
    print("\n" + "="*80)
    print("CATEGORY BREAKDOWN")
    print("="*80 + "\n")
    
    for category in sorted(summary['categories'].keys()):
        snippets_in_category = [s for s in results if s.category == category]
        print(f"\n{category.upper()}")
        print(f"Count: {len(snippets_in_category)}")
        print(f"Examples:")
        for snippet in snippets_in_category[:2]:
            print(f"  - {snippet.explanation}")
    
    # Display statistics
    print("\n" + "="*80)
    print("STATISTICS")
    print("="*80)
    
    total_code_lines = sum(s.original_code.count('\n') for s in results)
    total_code_chars = sum(len(s.original_code) for s in results)
    
    print(f"Total Code Lines:          {total_code_lines:,}")
    print(f"Total Code Characters:     {total_code_chars:,}")
    print(f"Average Snippet Size:      {total_code_chars // len(results) if results else 0} chars")
    print(f"Valid Percentage:          {(summary['valid_snippets'] / summary['total_snippets'] * 100):.1f}%")
    
    # Export to JSON
    print("\n" + "="*80)
    print("EXPORTING RESULTS")
    print("="*80 + "\n")
    
    output_file = "/Volumes/WS4TB/snipperdoodle/python-agent-service/processed_snippets.json"
    with open(output_file, 'w') as f:
        json.dump(summary, f, indent=2)
    print(f"✓ Results exported to: {output_file}")
    
    print("\n" + "="*80)
    print("PROCESSING COMPLETE")
    print("="*80 + "\n")

if __name__ == "__main__":
    main()
