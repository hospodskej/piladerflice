// On the Kontakt page the "Ceník" nav item is active while the URL ends in
// #cenik, "Kontakt" otherwise.
const updateNavHighlight = () => {
    const cenikLink = document.getElementById('nav-cenik');
    const kontaktLink = document.getElementById('nav-kontakt');
    if (!/^\/(at\/)?kontakt\/?$/.test(window.location.pathname)) return;

    const onCenik = window.location.hash === '#cenik';
    cenikLink?.classList.toggle('active', onCenik);
    kontaktLink?.classList.toggle('active', !onCenik);
};

// turbo:load also fires on the first page load; the hashchange listener is
// added once, not on every visit.
document.addEventListener("turbo:load", updateNavHighlight);
window.addEventListener("hashchange", updateNavHighlight);
