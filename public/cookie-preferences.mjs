const noticeKey = 'koledar365:cookie-preferences:v1';
const cityConsentKey = 'k365.consent';
const analyticsConsentKey = 'k365.analytics-consent';
const lifetime = 180 * 86400000;
const measurementId = document.getElementById('cookie-preferences-runtime')?.dataset.ga4MeasurementId || '';
const validMeasurementId = /^G-[A-Z0-9]+$/.test(measurementId);
let tagStarted = false;

function read(key) {
  try {
    return JSON.parse(localStorage.getItem(key));
  } catch {
    return null;
  }
}

function save(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
    return true;
  } catch {
    return false;
  }
}

function removeRememberedCity() {
  try {
    localStorage.removeItem('k365.city');
  } catch {
    // The calendar and forecast still work when browser storage is unavailable.
  }
}

function cityChoice() {
  const record = read(cityConsentKey);
  return record?.version === 2 && Number.isFinite(record.expiresAt) && record.expiresAt > Date.now() ? record : null;
}

function chooseCity(allowed) {
  const saved = save(cityConsentKey, {
    version: 2,
    preferences: allowed,
    analytics: false,
    advertising: false,
    expiresAt: Date.now() + lifetime,
  });
  if (!allowed) removeRememberedCity();
  document.dispatchEvent(new CustomEvent('k365:consent', { detail: { preferences: allowed && saved } }));
  return saved;
}

function analyticsChoice() {
  const record = read(analyticsConsentKey);
  return record?.version === 1 && typeof record.allowed === 'boolean'
    && Number.isFinite(record.expiresAt) && record.expiresAt > Date.now() ? record : null;
}

function removeAnalyticsCookies() {
  try {
    const names = document.cookie.split(';').map(item => item.trim().split('=')[0])
      .filter(name => name === '_ga' || name.startsWith('_ga_'));
    for (const name of names) {
      document.cookie = `${name}=; Max-Age=0; path=/; SameSite=Lax; Secure`;
      document.cookie = `${name}=; Max-Age=0; path=/; domain=.koledar365.si; SameSite=Lax; Secure`;
    }
  } catch {
    // Some private browsing contexts deny cookie access altogether.
  }
}

function applyAnalyticsConsent(allowed) {
  if (!validMeasurementId) return;
  const disableKey = `ga-disable-${measurementId}`;
  const wasAllowed = window[disableKey] === false;
  if (tagStarted && allowed === wasAllowed) return;
  if (!allowed) {
    window[disableKey] = true;
    if (tagStarted && window.gtag) {
      window.gtag('consent', 'update', {
        analytics_storage: 'denied', ad_storage: 'denied',
        ad_user_data: 'denied', ad_personalization: 'denied',
      });
    }
    removeAnalyticsCookies();
    return;
  }

  window[disableKey] = false;
  window.dataLayer = window.dataLayer || [];
  window.gtag = window.gtag || function gtag() { window.dataLayer.push(arguments); };
  if (!tagStarted) {
    window.gtag('consent', 'default', {
      analytics_storage: 'denied', ad_storage: 'denied',
      ad_user_data: 'denied', ad_personalization: 'denied',
    });
    window.gtag('consent', 'update', {
      analytics_storage: 'granted', ad_storage: 'denied',
      ad_user_data: 'denied', ad_personalization: 'denied',
    });
    window.gtag('js', new Date());
    window.gtag('config', measurementId, {
      send_page_view: true,
      ...analyticsPageInfo(),
      cookie_expires: 60 * 24 * 60 * 60,
      cookie_update: false,
      allow_google_signals: false,
      allow_ad_personalization_signals: false,
    });
    const script = document.createElement('script');
    script.async = true;
    script.src = `https://www.googletagmanager.com/gtag/js?id=${encodeURIComponent(measurementId)}`;
    document.head.append(script);
    tagStarted = true;
  } else {
    // The initial config already counted this document. Saving preferences
    // or restoring a background tab must not report another page view.
    window.gtag('consent', 'update', {
      analytics_storage: 'granted', ad_storage: 'denied',
      ad_user_data: 'denied', ad_personalization: 'denied',
    });
  }
}

function chooseAnalytics(allowed) {
  const saved = save(analyticsConsentKey, {
    version: 1, allowed, expiresAt: Date.now() + lifetime,
  });
  const granted = allowed && saved;
  document.dispatchEvent(new CustomEvent('k365:analytics-consent', { detail: { allowed: granted } }));
  return saved;
}

function analyticsPageInfo() {
  const info = { page_location: location.origin + location.pathname };
  if (document.referrer) {
    try { info.page_referrer = new URL(document.referrer).origin; } catch { /* Omit invalid referrers. */ }
  }
  return info;
}

window.K365Preferences = { choice: cityChoice, choose: chooseCity };
if (cityChoice()?.preferences !== true) removeRememberedCity();
if (validMeasurementId) window[`ga-disable-${measurementId}`] = true;
document.addEventListener('k365:analytics-consent', event => applyAnalyticsConsent(event.detail.allowed));
applyAnalyticsConsent(analyticsChoice()?.allowed === true);

const notice = document.getElementById('storage-notice');
const dialog = document.querySelector('.cookie-preferences-dialog');
const city = document.getElementById('cookie-preferences');
const analytics = document.getElementById('cookie-analytics');
const status = dialog.querySelector('.cookie-preferences-status');
let closedOnPage = false;
let opener;

function noticeAcknowledged() {
  const record = read(noticeKey);
  return record?.version === 1 && Number.isFinite(record.savedAt) && record.expiresAt > Date.now()
    && record.expiresAt <= record.savedAt + lifetime;
}

function updateClearance() {
  const floating = !notice.hidden && getComputedStyle(notice).position === 'fixed';
  const height = floating ? Math.ceil(notice.getBoundingClientRect().height) : 0;
  const rootStyle = document.documentElement.style;
  const clearance = `${height}px`;
  if (rootStyle.getPropertyValue('--cookie-space') === clearance) return;
  rootStyle.setProperty('--cookie-space', clearance);
  document.dispatchEvent(new Event('k365:storage-notice-layout'));
}

function updateNotice() {
  notice.hidden = closedOnPage || noticeAcknowledged() || Boolean(cityChoice()) || Boolean(analyticsChoice());
  updateClearance();
}

function dismissNotice() {
  closedOnPage = true;
  updateNotice();
}

function acknowledgeNotice() {
  const savedAt = Date.now();
  save(noticeKey, { version: 1, savedAt, expiresAt: savedAt + lifetime });
  dismissNotice();
}

// A quick analytics decision must never change the separate city preference.
notice.querySelector('[data-storage-dismiss]:not([data-analytics-choice])')?.addEventListener('click', acknowledgeNotice);
for (const button of notice.querySelectorAll('[data-analytics-choice]')) {
  button.addEventListener('click', () => {
    if (chooseAnalytics(button.dataset.analyticsChoice === 'allow')) {
      acknowledgeNotice();
      return;
    }
    notice.querySelector('[data-cookie-open]').click();
    status.textContent = 'Izbire ni mogoče shraniti v tem brskalniku. Analitika ostaja izklopljena.';
    status.hidden = false;
  });
}
notice.querySelector('[data-storage-close]').addEventListener('click', dismissNotice);
notice.addEventListener('keydown', event => {
  if (event.key === 'Escape') dismissNotice();
});

dialog.querySelector('[data-cookie-cancel]').addEventListener('click', () => dialog.close());
dialog.addEventListener('close', () => opener?.focus({ preventScroll: true }));
dialog.querySelector('form').addEventListener('submit', event => {
  event.preventDefault();
  if (chooseCity(city.checked) && chooseAnalytics(analytics?.checked === true)) {
    updateNotice();
    dialog.close();
  } else {
    status.textContent = 'Izbire ni mogoče shraniti v tem brskalniku.';
    status.hidden = false;
  }
});

document.addEventListener('click', event => {
  const trigger = event.target.closest?.('[data-cookie-preferences], [data-cookie-open]');
  if (!trigger || dialog.open) return;
  event.preventDefault();
  opener = trigger;
  city.checked = cityChoice()?.preferences === true;
  if (analytics) analytics.checked = analyticsChoice()?.allowed === true;
  status.hidden = true;
  dialog.showModal();
});

window.addEventListener('storage', event => {
  if ([noticeKey, cityConsentKey, analyticsConsentKey, null].includes(event.key)) updateNotice();
  if ([analyticsConsentKey, null].includes(event.key)) applyAnalyticsConsent(analyticsChoice()?.allowed === true);
});
window.addEventListener('pageshow', event => {
  if (!event.persisted) return;
  applyAnalyticsConsent(analyticsChoice()?.allowed === true);
  updateNotice();
});
new ResizeObserver(updateClearance).observe(notice);
window.addEventListener('resize', updateClearance);
updateNotice();
