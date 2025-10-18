// Simple Prisma test
const { PrismaClient } = require('./app/node_modules/@prisma/client');

const prisma = new PrismaClient({
  datasources: {
    db: {
      url: 'postgresql://snipper:snipperpass@127.0.0.1:5433/snipperdoodle?schema=public'
    }
  },
  log: ['query', 'error', 'warn']
});

async function test() {
  console.log('🧪 Testing Prisma on port 5433...\n');
  
  try {
    console.log('Test 1: Count snippets');
    const count = await prisma.snippet.count();
    console.log(`✅ Found ${count} snippets\n`);
    
    console.log('Test 2: Fetch 5 snippets');
    const snippets = await prisma.snippet.findMany({ take: 5 });
    console.log(`✅ Retrieved ${snippets.length} snippets`);
    snippets.forEach(s => console.log(`   - ${s.title}`));
    
    console.log('\n✅ SUCCESS! Prisma is working!');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
    console.error('\nFull error:');
    console.error(error);
  } finally {
    await prisma.$disconnect();
  }
}

test();
