// Ustawienia użytkownika dzielone przez konwerter i stronę Ustawień.
// Wymaga kkStore (display.js) i I18N (i18n.js). Wszystko zapisane lokalnie.
window.kkPrefs = (function () {
  'use strict';

  // „Inne współczesne kalendarze": domyślna zawartość i kolejność
  var CONTEXT_DEFAULT = [
    'gregorian', 'hijri', 'julian', 'hebrew', 'coptic', 'byzantine',
    'seleucid', 'syriac', 'solarHijri', 'yazdgerdi', 'armenian',
    'ethiopian', 'roman', 'babylonian', 'macedonian', 'antiochene',
    'egyptian', 'olympiad', 'spanish', 'ilkhani', 'rumi'
  ];
  var CONTEXT_KEY = 'kalkal-context-cals';
  var FAV_KEY = 'kalkal-fav-cals';
  var COPY_KEY = 'kalkal-copy-mode';
  var COPY_MODES = ['default', 'era', 'dual'];

  // Zapisana lista identyfikatorów (bez powtórzeń i nieznanych) albo null, gdy nic nie zapisano
  function readList(key, isKnown) {
    var raw = null;
    try { raw = JSON.parse(kkStore.get(key)); } catch (e) {}
    if (!Array.isArray(raw)) return null;
    return raw.filter(function (id, i) { return isKnown(id) && raw.indexOf(id) === i; });
  }

  return {
    CONTEXT_DEFAULT: CONTEXT_DEFAULT,
    COPY_MODES: COPY_MODES,
    contextCals: function () {
      return readList(CONTEXT_KEY, function (id) { return CONTEXT_DEFAULT.indexOf(id) >= 0; })
        || CONTEXT_DEFAULT.slice();
    },
    // null albo lista równa domyślnej = brak własnego wyboru
    setContextCals: function (ids) {
      if (!ids || ids.join() === CONTEXT_DEFAULT.join()) kkStore.remove(CONTEXT_KEY);
      else kkStore.set(CONTEXT_KEY, JSON.stringify(ids));
    },
    favCals: function () {
      return readList(FAV_KEY, function (id) { return Object.prototype.hasOwnProperty.call(I18N.en.calendars, id); }) || [];
    },
    setFavCals: function (ids) {
      if (!ids.length) kkStore.remove(FAV_KEY);
      else kkStore.set(FAV_KEY, JSON.stringify(ids));
    },
    copyMode: function () {
      var v = kkStore.get(COPY_KEY);
      return COPY_MODES.indexOf(v) >= 0 ? v : 'default';
    },
    setCopyMode: function (v) { kkStore.set(COPY_KEY, v); }
  };
})();
