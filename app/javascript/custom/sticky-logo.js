// Shows the sticky logo bar once the page is scrolled past the header.
const updateStickyLogo = () => {
  const bar = document.getElementById("stickyLogoBar");
  const header = document.querySelector(".site-header");
  if (!bar || !header) return;

  bar.classList.toggle("is-visible", window.scrollY > header.offsetHeight);
};

// turbo:load also fires on the first page load; the window listeners are
// added once, not on every visit.
document.addEventListener("turbo:load", updateStickyLogo);
window.addEventListener("scroll", updateStickyLogo, { passive: true });
window.addEventListener("resize", updateStickyLogo);
