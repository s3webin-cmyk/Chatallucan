document.addEventListener('DOMContentLoaded', () => {
  const toggle = document.getElementById('menuToggle');
  const navLinks = document.getElementById('navLinks');

  if (toggle && navLinks) {
    toggle.addEventListener('click', () => {
      navLinks.classList.toggle('open');
    });
  }

  const reveals = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window) {
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('visible');
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12 }
    );
    reveals.forEach((el) => observer.observe(el));
  } else {
    reveals.forEach((el) => el.classList.add('visible'));
  }

  const contactForm = document.getElementById('supportForm');
  const formStatus = document.getElementById('formStatus');
  if (contactForm && formStatus) {
    contactForm.addEventListener('submit', (e) => {
      e.preventDefault();
      const name = (document.getElementById('name')?.value || '').trim();
      const email = (document.getElementById('email')?.value || '').trim();
      const topic = (document.getElementById('topic')?.value || 'General Support').trim();
      const message = (document.getElementById('message')?.value || '').trim();
      if (!name || !email || !message) {
        formStatus.textContent = 'Please complete all required fields.';
        formStatus.style.color = '#EC4899';
        return;
      }
      const subject = encodeURIComponent(`[Chat All U Can - ${topic}] ${name}`);
      const body = encodeURIComponent(`Name: ${name}\nEmail: ${email}\nTopic: ${topic}\n\n${message}`);
      formStatus.textContent = 'Opening your email app addressed to support@chatallucan.com...';
      formStatus.style.color = '#00F0FF';
      window.location.href = `mailto:support@chatallucan.com?subject=${subject}&body=${body}`;
    });
  }
});
