import { test, request } from '@playwright/test';
import { RedmineApi } from '../utils/redmine-api';
import playbook from '../playbook.json';

const PROJECT_ID = playbook.meta.project_id;
const BASE_URL = playbook.meta.base_url;

function getFutureDate(days: number): string {
  const date = new Date();
  date.setDate(date.getDate() + days);
  return date.toISOString().split('T')[0];
}

test('Seed Golden Data', async ({ }) => {
  const apiContext = await request.newContext({ baseURL: BASE_URL });
  const api = new RedmineApi(apiContext, BASE_URL);

  console.log(`Seeding dynamic data for project: ${PROJECT_ID}...`);

  // 1. Dynamic Issues
  // In Progress, 50% done, Due in 5 days
  await api.createIssue(
    PROJECT_ID, 
    'Implement Dark Mode', 
    'This is currently in progress.', 
    2, // Feature
    2, // Normal
    2, // In Progress (Status ID 2 usually)
    50, // 50%
    getFutureDate(5)
  );

  // Resolved, 100% done, Overdue
  await api.createIssue(
    PROJECT_ID, 
    'Fix login bug', 
    'This has been resolved.', 
    1, // Bug
    4, // High
    3, // Resolved (Status ID 3 usually)
    100,
    getFutureDate(-2), // Overdue by 2 days
    getFutureDate(-10) // Start date 10 days ago
  );

  // New, 0% done, Due Today
  await api.createIssue(
    PROJECT_ID, 
    'Update Documentation', 
    'Needs to be done today.', 
    3, // Support
    2, // Normal
    1, // New
    0,
    getFutureDate(0)
  );

  console.log('Dynamic issues created.');
});
