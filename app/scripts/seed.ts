import { PrismaClient } from '@prisma/client';
import { logDebug, logInfo } from '../lib/logger';

const prisma = new PrismaClient();

async function main() {
  logInfo('Starting database seed...');

  // Create default categories
  const categories = [
    {
      name: 'Patient Data Queries',
      description: 'Queries for retrieving patient information',
      color: '#3B82F6',
      icon: 'users',
    },
    {
      name: 'Clinical Data',
      description: 'Queries for clinical records and encounters',
      color: '#10B981',
      icon: 'stethoscope',
    },
    {
      name: 'Administrative',
      description: 'Administrative and operational queries',
      color: '#F59E0B',
      icon: 'settings',
    },
    {
      name: 'Reporting',
      description: 'Queries for generating reports',
      color: '#EF4444',
      icon: 'bar-chart',
    },
    {
      name: 'Data Quality',
      description: 'Queries for data validation and quality checks',
      color: '#8B5CF6',
      icon: 'check-circle',
    },
  ];

  for (const category of categories) {
    await prisma.category.upsert({
      where: { name: category.name },
      update: {},
      create: category,
    });
  }

  // Create default tags
  const tags = [
    { name: 'SELECT', description: 'Data retrieval queries', color: '#3B82F6' },
    { name: 'JOIN', description: 'Multi-table queries', color: '#10B981' },
    { name: 'AGGREGATE', description: 'Grouping and summary queries', color: '#F59E0B' },
    { name: 'STORED_PROCEDURE', description: 'Calls to stored procedures', color: '#EF4444' },
    { name: 'PERFORMANCE', description: 'Performance-critical queries', color: '#8B5CF6' },
  ];

  for (const tag of tags) {
    await prisma.tag.upsert({
      where: { name: tag.name },
      update: {},
      create: tag,
    });
  }

  // Create sample configuration
  await prisma.configuration.upsert({
    where: { key: 'default_llm_model' },
    update: { value: 'gpt-4' },
    create: {
      key: 'default_llm_model',
      value: 'gpt-4',
    },
  });

  await prisma.configuration.upsert({
    where: { key: 'max_file_size' },
    update: { value: 5242880 }, // 5MB
    create: {
      key: 'max_file_size',
      value: 5242880,
    },
  });

  logInfo('Database seed completed successfully');
}

main()
  .catch((e) => {
    console.error('Seed failed:', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
