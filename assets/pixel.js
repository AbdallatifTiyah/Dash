// Meta Pixel loader for the public pages.
// The Pixel ID and on/off switch are managed from the admin panel (/admin → Meta Pixel),
// stored in Supabase table `baseera_settings` (public read, admin write).
// Pages call window.dashTrack(eventName, params, isCustom) — calls made before the
// settings arrive are queued, and everything is a no-op while the Pixel is off.
(function () {
  var SUPABASE_URL = 'https://csehhfftneoszwvykqjp.supabase.co';
  var SUPABASE_KEY = 'sb_publishable_b63dw9KsAS5vkfKhcjDVGQ_Oz_Vj3Vv';
  var queue = [];
  var ready = false;
  var enabled = false;

  function send(event, params, custom) {
    try { window.fbq(custom ? 'trackCustom' : 'track', event, params || {}); } catch (e) {}
  }

  window.dashTrack = function (event, params, custom) {
    if (!ready) { queue.push([event, params, custom]); return; }
    if (enabled) send(event, params, custom);
  };

  function loadPixel(id) {
    /* Official Meta Pixel base code */
    !function (f, b, e, v, n, t, s) {
      if (f.fbq) return; n = f.fbq = function () {
        n.callMethod ? n.callMethod.apply(n, arguments) : n.queue.push(arguments);
      };
      if (!f._fbq) f._fbq = n; n.push = n; n.loaded = !0; n.version = '2.0';
      n.queue = []; t = b.createElement(e); t.async = !0;
      t.src = v; s = b.getElementsByTagName(e)[0];
      s.parentNode.insertBefore(t, s);
    }(window, document, 'script', 'https://connect.facebook.net/en_US/fbevents.js');
    window.fbq('init', id);
    window.fbq('track', 'PageView');
  }

  function finish() {
    ready = true;
    var pending = queue.splice(0);
    if (enabled) pending.forEach(function (a) { send(a[0], a[1], a[2]); });
  }

  fetch(SUPABASE_URL + '/rest/v1/baseera_settings?select=key,value', { headers: { apikey: SUPABASE_KEY } })
    .then(function (r) { return r.ok ? r.json() : []; })
    .then(function (rows) {
      var s = {};
      (rows || []).forEach(function (r) { s[r.key] = r.value; });
      var id = String(s.meta_pixel_id || '').trim();
      enabled = s.meta_pixel_enabled === 'true' && /^[0-9]{5,20}$/.test(id);
      if (enabled) loadPixel(id);
    })
    .catch(function () {})
    .then(finish, finish);
})();
