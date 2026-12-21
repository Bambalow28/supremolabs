const test = require('node:test');
const assert = require('node:assert');
const { isPrivateIp, parsePage, parseUrl } = require('./parse');

test('private and metadata addresses are refused', () => {
  for (const ip of ['127.0.0.1', '10.1.2.3', '192.168.0.9', '172.20.0.1', '169.254.169.254', '::1', 'fd00::1', '::ffff:10.0.0.1', '0.0.0.0'])
    assert.ok(isPrivateIp(ip), ip);
  for (const ip of ['8.8.8.8', '93.184.216.34', '172.32.0.1']) assert.ok(!isPrivateIp(ip), ip);
});

test('reads a JSON-LD product', () => {
  const html = `<script type="application/ld+json">{"@type":"Product","name":"Pour-over set","image":"/p.jpg","offers":{"price":"58.00"}}</script>`;
  const r = parsePage(html, 'https://www.kilnandco.example/shop/set');
  assert.deepStrictEqual(r, { title: 'Pour-over set', image: 'https://www.kilnandco.example/p.jpg', store: 'kilnandco.example', price: 58 });
});

test('falls back to open graph tags and the title', () => {
  const html = `<title>Lamp &amp; shade</title><meta property="og:image" content="https://x.example/l.png"><meta property="product:price:amount" content="$1,060.50">`;
  const r = parsePage(html, 'https://x.example/l');
  assert.strictEqual(r.title, 'Lamp & shade');
  assert.strictEqual(r.image, 'https://x.example/l.png');
  assert.strictEqual(r.price, 1060.5);
});

test('gives nulls, not guesses, when the page says nothing', () => {
  const r = parsePage('<html></html>', 'https://x.example/');
  assert.strictEqual(r.title, null);
  assert.strictEqual(r.price, null);
});

test('reads a price from an AggregateOffer, an offer list, or nested JSON-LD', () => {
  const agg = `<script type="application/ld+json">{"@type":"Product","name":"A","offers":{"@type":"AggregateOffer","lowPrice":"24.50","highPrice":"30"}}</script>`;
  assert.strictEqual(parsePage(agg, 'https://x.example/').price, 24.5);
  const list = `<script type="application/ld+json">{"@type":"Product","name":"B","offers":[{"priceSpecification":[{"price":"12"}]}]}</script>`;
  assert.strictEqual(parsePage(list, 'https://x.example/').price, 12);
  const nested = `<script type="application/ld+json">{"@type":"WebPage","mainEntity":{"@type":"ProductGroup","name":"C","hasVariant":[{"@type":"Product","offers":{"price":79}}]}}</script>`;
  assert.strictEqual(parsePage(nested, 'https://x.example/').price, 79);
});

test('reads a price from microdata, data attributes, Amazon markup and inline JSON', () => {
  assert.strictEqual(parsePage('<span itemprop="price" content="135.00">$135</span>', 'https://x.example/').price, 135);
  assert.strictEqual(parsePage('<div data-price="42.99"></div>', 'https://x.example/').price, 42.99);
  assert.strictEqual(parsePage('<span class="a-price"><span class="a-offscreen">$1,249.99</span></span>', 'https://x.example/').price, 1249.99);
  assert.strictEqual(parsePage('<script>window.p={"sku":"9","price":"60.00","x":1}</script>', 'https://x.example/').price, 60);
});

test('a sale price wins over the list price', () => {
  const html = `<meta property="product:price:amount" content="100"><meta property="product:sale_price:amount" content="80">`;
  assert.strictEqual(parsePage(html, 'https://x.example/').price, 80);
});

test('a walled-off store still gives a name and store from the link', () => {
  const r = parseUrl('https://www.clarks.com/en-us/wallabee-boot/26155516-p');
  assert.deepStrictEqual(r, { title: 'Wallabee Boot', image: null, store: 'clarks.com', price: null, fromLink: true });
  assert.strictEqual(parseUrl('https://www.amazon.com/Apple-AirPods-Pro-2/dp/B0D1XD1ZV3').title, 'Apple AirPods Pro 2');
  assert.strictEqual(parseUrl('https://www.etsy.com/listing/1234567890/').title, null);
  assert.strictEqual(parseUrl('https://shop.lululemon.com/p/womens-leggings/Align-Pant-28/_/prod2020012').title, 'Align Pant 28');
});
