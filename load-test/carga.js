// Uso: k6 run -e BASE_URL=http://<alb> load-test/carga.js
import http from 'k6/http';
import { check } from 'k6';

export const options = {
  stages: [
    { duration: '30s', target: 40 },
    { duration: '3m30s', target: 40 },
    { duration: '20s', target: 0 },
  ],
};

export default function () {
  const res = http.get(`${__ENV.BASE_URL}/api/products`);
  check(res, { 'status 200': (r) => r.status === 200 });
}
