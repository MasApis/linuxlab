import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 3,
  duration: '30s',
  maxRedirects: 0,
  thresholds: {
    http_req_duration: ['p(95)<1000'],
    checks: ['rate==1'],
  },
};

export default function () {
  for (const path of ['/', '/login', '/leaderboard']) {
    const response = http.get('https://linuxlab.my.id' + path);
    check(response, {
      [`${path} memberi HTTP 200`]: (r) => r.status === 200,
    });
    sleep(2);
  }
}