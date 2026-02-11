import { test, request } from '@playwright/test';
import { RedmineApi } from '../utils/redmine-api';
import playbook from '../playbook.json';

const PROJECT_ID = playbook.meta.project_id;
const BASE_URL = playbook.meta.base_url;

test('Seed Golden Data', async ({ }) => {
  const apiContext = await request.newContext({
    baseURL: BASE_URL
  });
  const api = new RedmineApi(apiContext, BASE_URL);

  console.log(`Seeding data for project: ${PROJECT_ID}...`);

  // 1. Create Versions
  await api.createVersion(PROJECT_ID, '1.0 - Alpha');
  await api.createVersion(PROJECT_ID, '2.0 - Beta');
  console.log('Versions created.');

  // 2. Create Issues
  // Bug
  await api.createIssue(PROJECT_ID, 'Login page CSS broken', 'The login page alignment is off on mobile devices.\n\n* Steps to reproduce:\n1. Open mobile\n2. Go to login', 1, 3);
  // Feature
  await api.createIssue(PROJECT_ID, 'Implement Dark Mode', 'We need a dark mode for the new theme.', 2, 2);
  // Support
  await api.createIssue(PROJECT_ID, 'User cannot reset password', 'User X reported issues resetting password.', 3, 4);
  
  // Nested Issues (Parent/Child) - Simple simulation by creating multiple
  for (let i = 1; i <= 5; i++) {
    await api.createIssue(PROJECT_ID, `Task #${i} for Milestone`, `This is a subtask description for task ${i}.`, 1, 2);
  }
  console.log('Issues created.');

  // 3. Create Wiki Pages
  const wikiContent = `h1. Golden Wiki Page

This is a test wiki page to verify theme styling.

h2. Text Formatting

* **Bold**
* *Italic*
* __Underline__
* -Strikethrough-

h2. Lists

* Item 1
* Item 2
** Nested Item 2.1

# Ordered 1
# Ordered 2

h2. Code

<pre><code class="ruby">
def hello_world
  puts "Hello Redmine"
end
</code></pre>

h2. Tables

|_. Header 1 |_. Header 2 |
| Cell 1 | Cell 2 |
| Cell 3 | Cell 4 |

h2. Quotes

> This is a blockquote.
> It spans multiple lines.
`;

  await api.createWikiPage(PROJECT_ID, 'Wiki', wikiContent);
  await api.createWikiPage(PROJECT_ID, 'Documentation', 'h1. Documentation\n\nRefer to the main page.');
  console.log('Wiki pages created.');

  // 4. Create News
  await api.createNews(PROJECT_ID, 'Welcome to Theme Dev', 'Project launched!', 'We are starting the development of the new theme today.');
  console.log('News created.');

  console.log('Seeding complete!');
});
