.pragma library
// Small fuzzy matcher for the launcher. Pure functions, no QML dependencies.
// score(query, text): -1 when not all query characters occur in order;
// otherwise higher is better: prefix > word start > plain subsequence.

function fold(s) {
    return String(s || "").toLowerCase()
        .normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        .replace(/ß/g, "ss");
}

function scoreToken(q, t) {
    if (!q.length) return 0;
    if (t.indexOf(q) === 0) return 1000 - t.length;
    var words = t.split(/[\s\-_.]+/);
    for (var w = 0; w < words.length; w++) {
        if (words[w].indexOf(q) === 0) return 700 - w * 10 - t.length;
    }
    var idx = t.indexOf(q);
    if (idx > 0) return 500 - idx - t.length;
    // subsequence with gap penalty
    var pos = -1, gaps = 0;
    for (var i = 0; i < q.length; i++) {
        var next = t.indexOf(q[i], pos + 1);
        if (next < 0) return -1;
        if (pos >= 0) gaps += next - pos - 1;
        pos = next;
    }
    return Math.max(1, 300 - gaps * 5 - t.length);
}

function score(query, text) {
    var t = fold(text);
    var tokens = fold(query).split(/\s+/).filter(function (x) { return x.length; });
    if (!tokens.length) return 0;
    var total = 0;
    for (var i = 0; i < tokens.length; i++) {
        var s = scoreToken(tokens[i], t);
        if (s < 0) return -1;
        total += s;
    }
    return total / tokens.length;
}

function entryScore(query, entry) {
    var best = score(query, entry.name);
    var extra = [entry.genericName, entry.comment].concat(entry.keywords || []);
    for (var i = 0; i < extra.length; i++) {
        if (!extra[i]) continue;
        var s = score(query, extra[i]);
        if (s >= 0) best = Math.max(best, s * 0.6);
    }
    return best;
}

function rank(query, entries, limit) {
    limit = limit || 8;
    if (!fold(query).trim().length) return entries.slice(0, limit);
    var scored = [];
    for (var i = 0; i < entries.length; i++) {
        var s = entryScore(query, entries[i]);
        if (s >= 0) scored.push({ e: entries[i], s: s, i: i });
    }
    scored.sort(function (a, b) { return b.s - a.s || a.i - b.i; });
    return scored.slice(0, limit).map(function (x) { return x.e; });
}
