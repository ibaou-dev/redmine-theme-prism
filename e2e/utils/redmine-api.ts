import { APIRequestContext, expect } from '@playwright/test';

export class RedmineApi {
  constructor(private request: APIRequestContext, private baseUrl: string) {}

  private authHeader() {
    return {
      'Authorization': 'Basic YWRtaW46YWRtaW5fcmVkbWluZQ==',
      'Content-Type': 'application/json'
    };
  }

  async createIssue(projectId: string, subject: string, description: string, trackerId: number = 1, priorityId: number = 2, statusId: number = 1, doneRatio: number = 0, dueDate: string | null = null, startDate: string | null = null) {
    const data: any = {
      project_id: projectId,
      subject: subject,
      description: description,
      tracker_id: trackerId,
      priority_id: priorityId,
      status_id: statusId,
      done_ratio: doneRatio
    };
    if (dueDate) data.due_date = dueDate;
    if (startDate) data.start_date = startDate;

    const response = await this.request.post(`${this.baseUrl}/issues.json`, {
      headers: this.authHeader(),
      data: { issue: data }
    });
    if (!response.ok()) {
        console.error(`Failed to create issue: ${response.status()} ${response.statusText()}`);
        console.error(await response.text());
    }
    expect(response.ok()).toBeTruthy();
    return response.json();
  }

  async createWikiPage(projectId: string, title: string, content: string) {
    const response = await this.request.put(`${this.baseUrl}/projects/${projectId}/wiki/${title}.json`, {
      headers: this.authHeader(),
      data: { wiki_page: { text: content } }
    });
    expect(response.ok()).toBeTruthy();
  }

  async createVersion(projectId: string, name: string) {
    const response = await this.request.post(`${this.baseUrl}/projects/${projectId}/versions.json`, {
      headers: this.authHeader(),
      data: { version: { name: name, status: 'open' } }
    });
    // ignore if exists
    return response.json().catch(() => {});
  }

  async createNews(projectId: string, title: string, summary: string, description: string) {
    const response = await this.request.post(`${this.baseUrl}/projects/${projectId}/news.json`, {
      headers: this.authHeader(),
      data: { news: { title, summary, description } }
    });
    // ignore if exists
    return response.json().catch(() => {});
  }
}
