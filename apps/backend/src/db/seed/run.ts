import type { Database } from '../client';
import { db, sqlClient } from '../client';
import { budgetStays, localRules, transitCorridors } from '../schema';
import { CURATED_BUDGET_STAYS, CURATED_LOCAL_RULES, CURATED_TRANSIT_CORRIDORS } from './data';

/**
 * Idempotently seeds verified local rules, curated budget stays, and transit corridors,
 * inserting any new entries missing from the database.
 */
export async function seedDatabase(targetDb: Database = db): Promise<void> {
  const existingRules = await targetDb.select({ title: localRules.title }).from(localRules);
  const existingRuleTitles = new Set(existingRules.map((r) => r.title));
  const missingRules = CURATED_LOCAL_RULES.filter((r) => !existingRuleTitles.has(r.title));
  if (missingRules.length > 0) {
    await targetDb.insert(localRules).values(missingRules);
  }

  const existingStays = await targetDb.select({ name: budgetStays.name }).from(budgetStays);
  const existingStayNames = new Set(existingStays.map((s) => s.name));
  const missingStays = CURATED_BUDGET_STAYS.filter((s) => !existingStayNames.has(s.name));
  if (missingStays.length > 0) {
    await targetDb.insert(budgetStays).values(missingStays);
  }

  const existingTransit = await targetDb
    .select({ title: transitCorridors.title })
    .from(transitCorridors);
  const existingTransitTitles = new Set(existingTransit.map((t) => t.title));
  const missingCorridors = CURATED_TRANSIT_CORRIDORS.filter(
    (t) => !existingTransitTitles.has(t.title),
  );
  if (missingCorridors.length > 0) {
    await targetDb.insert(transitCorridors).values(missingCorridors);
  }
}

if (import.meta.main) {
  await seedDatabase(db);
  console.log('Seeded Nitikara database with curated rules, stays, and transit corridors.');
  await sqlClient.end();
}
