.pragma library

// NOAA solar position approximation, good to a minute or two.
// returns sunrise and sunset as minutes after local midnight.
function times(date, lat, lon) {
    const start = new Date(date.getFullYear(), 0, 0);
    const n = Math.floor((date - start) / 86400000);
    const g = 2 * Math.PI / 365 * (n - 1);
    const eq = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
    const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
    const rad = Math.PI / 180;
    const phi = lat * rad;
    let c = Math.cos(90.833 * rad) / (Math.cos(phi) * Math.cos(decl)) - Math.tan(phi) * Math.tan(decl);
    // polar day or night: fall back to fixed evening hours
    if (!isFinite(c) || c < -1 || c > 1)
        return { sunrise: 420, sunset: 1200 };
    const ha = Math.acos(c) / rad;
    const offset = -date.getTimezoneOffset();
    const wrap = m => ((Math.round(m) % 1440) + 1440) % 1440;
    return {
        sunrise: wrap(720 - 4 * (lon + ha) - eq + offset),
        sunset: wrap(720 - 4 * (lon - ha) - eq + offset)
    };
}

// a time zone's offset points roughly at its longitude
function guessLongitude(date) {
    return -date.getTimezoneOffset() / 4;
}

function parse(text, fallback) {
    const m = /^(\d{1,2}):(\d{2})$/.exec((text || "").trim());
    if (!m)
        return fallback;
    const h = parseInt(m[1]), mm = parseInt(m[2]);
    return h < 24 && mm < 60 ? h * 60 + mm : fallback;
}

function fmt(min) {
    const h = Math.floor(min / 60), m = min % 60;
    return `${h < 10 ? "0" : ""}${h}:${m < 10 ? "0" : ""}${m}`;
}

function within(now, start, end) {
    if (start === end)
        return false;
    return start < end ? now >= start && now < end : now >= start || now < end;
}
