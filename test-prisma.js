// Test Prisma connection
const { PrismaClient } = require('./app/node_modules/@prisma/client');

const prisma = new PrismaClient({
  datasources: {
    db: {
      url: 'postgresql://snipper:snipperpass@localhost:5432/snipperdoodle?schema=public'
    }
  }
});

async function test() {
  console.log('🧪 Testing Prisma connection...\n');
  
  try {
    // Test 1: Count snippets
    console.log('Test 1: Count snippets');
    const count = await prisma.snippet.count();
    console.log(`✅ Found ${count} snippets\n`);
    
    // Test 2: Create a snippet
    console.log('Test 2: Create snippet');
    const snippet = await prisma.snippet.create({
      data: {
        title: 'Prisma Test Snippet',
        content: 'SELECT * FROM test_table;',
        fileName: 'test.sql',
        fileSize: 100,
        sqlDialect: 'SQL Server 2014',
        analysisStatus: 'pending',
      }
    });
    console.log(`✅ Created snippet: ${snippet.id}\n`);
    
    // Test 3: Read it back
    console.log('Test 3: Read snippet');
    const found = await prisma.snippet.findUnique({
      where: { id: snippet.id }
    });
    console.log(`✅ Found: ${found.title}\n`);
    
    // Test 4: List all
    console.log('Test 4: List all snippets');
    const all = await prisma.snippet.findMany({ take: 5 });
    console.log(`✅ Total: ${all.length} snippets`);
    all.forEach(s => console.log(`   - ${s.title}`));
    
    console.log('\n✅ All tests passed!');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
    console.error(error);
  } finally {
    await prisma.$disconnect();
  }
}

test();
