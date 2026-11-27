// Test rapide de bout en bout (Node >= 18). Le serveur doit tourner : node backend/server.js
// Usage : node tests/smoke-test.js [http://localhost:3000]
const BASE = process.argv[2] || 'http://localhost:3000';
const NS = 'http://meteo.example.com/conversion';
let ok = 0, ko = 0;

const check = (nom, cond, detail = '') => {
  cond ? ok++ : ko++;
  console.log(`${cond ? 'OK  ' : 'FAIL'} ${nom}${cond ? '' : '  -> ' + detail}`);
};
const json = (method, path, body) =>
  fetch(BASE + path, { method, headers: { 'Content-Type': 'application/json' }, body: body && JSON.stringify(body) });
const soap = async (op, params) => {
  const p = Object.entries(params).map(([k, v]) => `<m:${k}>${v}</m:${k}>`).join('');
  const r = await fetch(BASE + '/soap', {
    method: 'POST',
    headers: { 'Content-Type': 'text/xml; charset=utf-8', SOAPAction: `${NS}/${op}` },
    body: `<soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/" xmlns:m="${NS}"><soap:Body><m:${op}>${p}</m:${op}></soap:Body></soap:Envelope>`,
  });
  return { status: r.status, text: await r.text() };
};

(async () => {
  // REST : météo
  let r = await json('GET', '/meteo/Tunis');
  const m = await r.json();
  check('GET /meteo/Tunis (nécessite OWM_KEY valide)', r.status === 200 && m.previsions?.length > 0, `${r.status} ${JSON.stringify(m)}`);
  r = await json('GET', '/meteo/villeinexistantexyz');
  check('GET /meteo/ville inconnue -> 404', r.status === 404, r.status);

  // REST : favoris CRUD
  r = await json('POST', '/favoris', { ville: 'TestVille' });
  const fav = await r.json();
  check('POST /favoris -> 201', r.status === 201, r.status);
  check('POST doublon -> 409', (await json('POST', '/favoris', { ville: 'TestVille' })).status === 409);
  r = await json('PUT', `/favoris/${fav.id}`, { ville: 'Modifiee' });
  check('PUT /favoris/:id', r.status === 200 && (await r.json()).ville === 'Modifiee');
  r = await json('GET', '/favoris');
  check('GET /favoris contient la ville', (await r.json()).some((f) => f.ville === 'Modifiee'));
  check('DELETE /favoris/:id -> 204', (await json('DELETE', `/favoris/${fav.id}`)).status === 204);
  check('DELETE déjà supprimé -> 404', (await json('DELETE', `/favoris/${fav.id}`)).status === 404);

  // SOAP
  r = await fetch(BASE + '/soap?wsdl');
  check('GET /soap?wsdl', r.status === 200 && (await r.text()).includes('ConversionMeteo'));
  let s = await soap('celsiusEnFahrenheit', { temperature: 21 });
  check('SOAP celsiusEnFahrenheit(21) = 69.8', s.text.includes('69.8'), s.text);
  s = await soap('indiceConfort', { temperature: 21, humidite: 59, vent: 4.1 });
  check('SOAP indiceConfort -> Conditions agréables', s.text.includes('Conditions agréables'), s.text);
  s = await soap('indiceConfort', { temperature: 2, humidite: 80, vent: 10 });
  check('SOAP indiceConfort -> Très froid', s.text.includes('Très froid'), s.text);

  console.log(`\n${ok} réussis, ${ko} échoués`);
  process.exit(ko ? 1 : 0);
})().catch((e) => { console.error('Serveur injoignable ?', e.message); process.exit(1); });
