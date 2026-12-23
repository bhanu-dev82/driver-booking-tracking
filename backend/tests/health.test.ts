import request from 'supertest';
import { expect, it } from 'vitest';
import { createTestApi } from './helpers.js';

it('reports that the API is up', async () => {
  const res = await request(createTestApi().app).get('/health');
  expect(res.status).toBe(200);
  expect(res.body).toEqual({ status: 'ok' });
});
