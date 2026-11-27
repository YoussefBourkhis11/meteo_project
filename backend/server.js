// Backend SOA (sans aucune dépendance npm) : REST (météo + favoris) + SOAP (ConversionMeteo)
// Node.js >= 18. Lancer :  OWM_KEY=xxxx node server.js
const http = require('http');

const PORT = 3001;
const API_KEY = process.env.OWM_KEY || 'c109c07bc4df77a88c923e6407aef864';
const OWM = 'https://api.openweathermap.org/data/2.5';

const send = (res, code, body, type = 'application/json') => {
  res.writeHead(code, { 'Content-Type': `${type}; charset=utf-8` });
  res.end(body === undefined ? undefined : typeof body === 'string' ? body : JSON.stringify(body));
};
const readBody = (req) =>
  new Promise((ok) => { let d = ''; req.on('data', (c) => (d += c)); req.on('end', () => ok(d)); });

/* ---------------- REST : météo ---------------- */
async function meteo(ville, res) {
  const q = encodeURIComponent(ville);
  const p = `units=metric&lang=fr&appid=${API_KEY}`;
  const [cr, fr] = await Promise.all([fetch(`${OWM}/weather?q=${q}&${p}`), fetch(`${OWM}/forecast?q=${q}&${p}`)]);
  if (cr.status === 404) return send(res, 404, { erreur: 'Ville introuvable' });
  if (!cr.ok || !fr.ok) return send(res, 502, { erreur: `Erreur API météo externe (${cr.status}) - vérifiez OWM_KEY` });
  const c = await cr.json();
  const f = await fr.json();
  let jours = f.list.filter((e) => e.dt_txt.includes('12:00:00'));
  if (jours.length === 0) jours = f.list.filter((_, i) => i % 8 === 0);
  send(res, 200, {
    ville: c.name,
    pays: c.sys.country,
    temperature: c.main.temp,
    description: c.weather[0].description,
    icone: c.weather[0].icon,
    humidite: c.main.humidity,
    vent: Math.round(c.wind.speed * 3.6 * 10) / 10, // m/s -> km/h
    pression: c.main.pressure,
    previsions: jours.slice(0, 5).map((e) => ({
      date: e.dt_txt.split(' ')[0],
      temperature: e.main.temp,
      description: e.weather[0].description,
      icone: e.weather[0].icon,
    })),
  });
}

/* ---------------- REST : favoris (CRUD, en mémoire) ---------------- */
let favoris = [{ id: 1, ville: 'Tunis' }, { id: 2, ville: 'Sfax' }];
let nextId = 3;

async function favorisRoute(req, res, parts) {
  const id = parts[1] ? Number(parts[1]) : null;
  if (req.method === 'GET' && !id) return send(res, 200, favoris);

  if (req.method === 'POST' && !id) {
    const ville = (JSON.parse((await readBody(req)) || '{}').ville || '').trim();
    if (!ville) return send(res, 400, { erreur: 'ville requise' });
    if (favoris.some((f) => f.ville.toLowerCase() === ville.toLowerCase()))
      return send(res, 409, { erreur: 'Ville déjà en favoris' });
    const fav = { id: nextId++, ville };
    favoris.push(fav);
    return send(res, 201, fav);
  }

  if (req.method === 'PUT' && id) {
    const fav = favoris.find((f) => f.id === id);
    if (!fav) return send(res, 404, { erreur: 'Favori introuvable' });
    const ville = (JSON.parse((await readBody(req)) || '{}').ville || '').trim();
    if (!ville) return send(res, 400, { erreur: 'ville requise' });
    fav.ville = ville;
    return send(res, 200, fav);
  }

  if (req.method === 'DELETE' && id) {
    const n = favoris.length;
    favoris = favoris.filter((f) => f.id !== id);
    return favoris.length === n ? send(res, 404, { erreur: 'Favori introuvable' }) : send(res, 204);
  }
  send(res, 405, { erreur: 'Méthode non supportée' });
}

/* ---------------- SOAP : ConversionMeteo ---------------- */
const NS = 'http://meteo.example.com/conversion';
const wsdl = `<?xml version="1.0" encoding="UTF-8"?>
<definitions name="ConversionMeteo" targetNamespace="${NS}"
  xmlns:tns="${NS}" xmlns:xsd="http://www.w3.org/2001/XMLSchema"
  xmlns:soap="http://schemas.xmlsoap.org/wsdl/soap/"
  xmlns="http://schemas.xmlsoap.org/wsdl/">
  <types>
    <xsd:schema targetNamespace="${NS}" elementFormDefault="qualified">
      <xsd:element name="celsiusEnFahrenheit"><xsd:complexType><xsd:sequence>
        <xsd:element name="temperature" type="xsd:double"/>
      </xsd:sequence></xsd:complexType></xsd:element>
      <xsd:element name="celsiusEnFahrenheitResponse"><xsd:complexType><xsd:sequence>
        <xsd:element name="resultat" type="xsd:double"/>
      </xsd:sequence></xsd:complexType></xsd:element>
      <xsd:element name="indiceConfort"><xsd:complexType><xsd:sequence>
        <xsd:element name="temperature" type="xsd:double"/>
        <xsd:element name="humidite" type="xsd:double"/>
        <xsd:element name="vent" type="xsd:double"/>
      </xsd:sequence></xsd:complexType></xsd:element>
      <xsd:element name="indiceConfortResponse"><xsd:complexType><xsd:sequence>
        <xsd:element name="message" type="xsd:string"/>
      </xsd:sequence></xsd:complexType></xsd:element>
    </xsd:schema>
  </types>
  <message name="celsiusEnFahrenheitIn"><part name="parameters" element="tns:celsiusEnFahrenheit"/></message>
  <message name="celsiusEnFahrenheitOut"><part name="parameters" element="tns:celsiusEnFahrenheitResponse"/></message>
  <message name="indiceConfortIn"><part name="parameters" element="tns:indiceConfort"/></message>
  <message name="indiceConfortOut"><part name="parameters" element="tns:indiceConfortResponse"/></message>
  <portType name="ConversionMeteoPortType">
    <operation name="celsiusEnFahrenheit">
      <input message="tns:celsiusEnFahrenheitIn"/><output message="tns:celsiusEnFahrenheitOut"/>
    </operation>
    <operation name="indiceConfort">
      <input message="tns:indiceConfortIn"/><output message="tns:indiceConfortOut"/>
    </operation>
  </portType>
  <binding name="ConversionMeteoBinding" type="tns:ConversionMeteoPortType">
    <soap:binding style="document" transport="http://schemas.xmlsoap.org/soap/http"/>
    <operation name="celsiusEnFahrenheit">
      <soap:operation soapAction="${NS}/celsiusEnFahrenheit"/>
      <input><soap:body use="literal"/></input><output><soap:body use="literal"/></output>
    </operation>
    <operation name="indiceConfort">
      <soap:operation soapAction="${NS}/indiceConfort"/>
      <input><soap:body use="literal"/></input><output><soap:body use="literal"/></output>
    </operation>
  </binding>
  <service name="ConversionMeteoService">
    <port name="ConversionMeteoPort" binding="tns:ConversionMeteoBinding">
      <soap:address location="http://localhost:${PORT}/soap"/>
    </port>
  </service>
</definitions>`;

const WSDL = wsdl;
const tag = (xml, name) => {
  const m = new RegExp(`<(?:\\w+:)?${name}[^>]*>([^<]*)</(?:\\w+:)?${name}>`).exec(xml);
  return m ? m[1].trim() : '';
};
const esc = (t) => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const envelope = (inner) =>
  `<?xml version="1.0" encoding="UTF-8"?><soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">` +
  `<soap:Body>${inner}</soap:Body></soap:Envelope>`;

function celsiusEnFahrenheit(t) { return (t * 9) / 5 + 32; }
function indiceConfort(t, h, v) {
  if (t < 5) return 'Très froid, couvrez-vous bien';
  if (t < 15) return 'Frais, prévoyez une veste';
  if (t > 35) return 'Chaleur extrême, restez à l’ombre';
  if (t > 28 && h > 65) return 'Chaud et lourd, hydratez-vous';
  if (v > 40) return 'Très venteux, soyez prudent';
  return 'Conditions agréables';
}

async function soapRoute(req, res, url) {
  if (req.method === 'GET') return send(res, 200, WSDL, 'text/xml'); // /soap?wsdl
  const xml = await readBody(req);
  const op = /<(?:\w+:)?(celsiusEnFahrenheit|indiceConfort)[\s>\/]/.exec(xml);
  if (!op) {
    return send(res, 500, envelope('<soap:Fault><faultcode>soap:Client</faultcode><faultstring>Opération inconnue</faultstring></soap:Fault>'), 'text/xml');
  }
  const t = parseFloat(tag(xml, 'temperature'));
  let inner;
  if (op[1] === 'celsiusEnFahrenheit') {
    inner = `<tns:celsiusEnFahrenheitResponse xmlns:tns="${NS}"><tns:resultat>${celsiusEnFahrenheit(t)}</tns:resultat></tns:celsiusEnFahrenheitResponse>`;
  } else {
    const msg = indiceConfort(t, parseFloat(tag(xml, 'humidite')), parseFloat(tag(xml, 'vent')));
    inner = `<tns:indiceConfortResponse xmlns:tns="${NS}"><tns:message>${esc(msg)}</tns:message></tns:indiceConfortResponse>`;
  }
  send(res, 200, envelope(inner), 'text/xml');
}

/* ---------------- Serveur HTTP (CORS pour Flutter Web) ---------------- */
http
  .createServer(async (req, res) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, SOAPAction');
    if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }

    const url = new URL(req.url, 'http://localhost');
    const parts = url.pathname.split('/').filter(Boolean).map(decodeURIComponent);
    try {
      if (parts[0] === 'meteo' && parts[1] && req.method === 'GET') return await meteo(parts[1], res);
      if (parts[0] === 'favoris') return await favorisRoute(req, res, parts);
      if (parts[0] === 'soap') return await soapRoute(req, res, url);
      send(res, 404, { erreur: 'Route inconnue' });
    } catch (e) {
      send(res, 500, { erreur: e.message });
    }
  })
  .listen(PORT, () => {
    console.log(`Serveur démarré sur le port ${PORT}`);
    console.log(`REST : http://localhost:${PORT}/meteo/Tunis`);
    console.log(`SOAP : http://localhost:${PORT}/soap?wsdl`);
    if (API_KEY.startsWith('YOUR_')) console.log('ATTENTION : clé OWM_KEY non définie !');
  });
