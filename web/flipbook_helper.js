// web/flipbook_helper.js

window._pageFlipInstance = null;
window._flipAudio = null;
window._flipAudioEnabled = true;
window._flipAudioUnlocked = false;

function loadPageFlipLib() {
  return new Promise((resolve, reject) => {
    if (window.St && window.St.PageFlip) {
      resolve(window.St.PageFlip);
      return;
    }
    const savedDefine = window.define;
    window.define = undefined;

    const script = document.createElement("script");
    script.src = "https://cdn.jsdelivr.net/npm/page-flip@2.0.7/dist/js/page-flip.browser.js";
    script.onload = () => {
      window.define = savedDefine;
      resolve(window.St.PageFlip);
    };
    script.onerror = (err) => {
      window.define = savedDefine;
      reject(err);
    };
    document.head.appendChild(script);
  });
}

function initFlipAudio() {
  if (!window._flipAudio) {
    const audio = new Audio("/audio/page_Flip.mp3");
    audio.preload = "auto";
    audio.volume = 0.8;
    window._flipAudio = audio;
  }
}

window.unlockFlipAudio = async function () {
  initFlipAudio();
  if (window._flipAudioUnlocked) return;
  try {
    const audio = window._flipAudio;
    audio.volume = 0;
    await audio.play();
    audio.pause();
    audio.currentTime = 0;
    audio.volume = 0.8;
    window._flipAudioUnlocked = true;
  } catch (e) {
    console.log("Audio unlock:", e);
  }
};

window.setFlipAudioEnabled = function (enabled) {
  window._flipAudioEnabled = enabled;
  if (!enabled && window._flipAudio) {
    window._flipAudio.pause();
    window._flipAudio.currentTime = 0;
  }
};

function playFlipSound() {
  if (!window._flipAudioEnabled || !window._flipAudio) return;
  try {
    window._flipAudio.currentTime = 0;
    window._flipAudio.volume = 0.8;
    window._flipAudio.play().catch(() => {});
  } catch (e) {}
}

window.initJasprFlipBook = async function (pageBaseUrl, totalPages, apiBookWidth, apiBookHeight) {
  try {
    await loadPageFlipLib();
    initFlipAudio();

    const mount = document.getElementById("jaspr-flipbook-mount");
    if (!mount) return;

    if (window._pageFlipInstance) {
      try {
        window._pageFlipInstance.destroy();
      } catch (e) {}
      window._pageFlipInstance = null;
    }

    mount.innerHTML = "";
    mount.style.touchAction = "none";

    const bookEl = document.createElement("div");
    bookEl.id = "jaspr-flipbook-el";
    bookEl.style.margin = "0 auto";
    bookEl.style.touchAction = "none";
    mount.appendChild(bookEl);

    // Pehle touch ya click par audio unlock karo taaki mobile swipe par bhi sound aaye
    bookEl.addEventListener("pointerdown", () => window.unlockFlipAudio(), { passive: true });
    bookEl.addEventListener("touchstart", () => window.unlockFlipAudio(), { passive: true });

    const width = window.innerWidth;
    const height = window.innerHeight;
    const isMobile = width < 768;
    const aspectRatio = (apiBookWidth && apiBookHeight) ? (apiBookWidth / apiBookHeight) : (1905 / 2367);

    let bookWidth = 500;
    let bookHeight = 620;

    if (isMobile) {
      const availableWidth = Math.min(width - 84, 520);
      const availableHeight = Math.min(height - 155, 720);
      let finalWidth = availableWidth;
      let finalHeight = finalWidth / aspectRatio;
      if (finalHeight > availableHeight) {
        finalHeight = availableHeight;
        finalWidth = finalHeight * aspectRatio;
      }
      bookWidth = Math.max(220, Math.floor(finalWidth));
      bookHeight = Math.max(300, Math.floor(finalHeight));
    } else {
      const availableWidth = Math.min(width - 130, 1450);
      const availableHeight = Math.min(height - 155, 760);
      let finalWidth = Math.floor(availableWidth / 2);
      let finalHeight = finalWidth / aspectRatio;
      if (finalHeight > availableHeight) {
        finalHeight = availableHeight;
        finalWidth = finalHeight * aspectRatio;
      }
      bookWidth = Math.max(300, Math.floor(finalWidth));
      bookHeight = Math.max(400, Math.floor(finalHeight));
    }

    for (let i = 1; i <= totalPages; i++) {
      const pageDiv = document.createElement("div");
      pageDiv.className = "relative h-full w-full overflow-hidden bg-white";
      pageDiv.style.touchAction = "none";
      const img = document.createElement("img");
      img.src = `${pageBaseUrl}${i}.jpg`;
      img.alt = `Page ${i}`;
      img.draggable = false;
      img.className = "block h-full w-full object-contain select-none pointer-events-none";
      pageDiv.appendChild(img);
      bookEl.appendChild(pageDiv);
    }

    const pageFlip = new window.St.PageFlip(bookEl, {
      width: bookWidth,
      height: bookHeight,
      size: "fixed",
      minWidth: 220,
      maxWidth: 800,
      minHeight: 300,
      maxHeight: 850,
      showPageCorners: true,
      showCover: true,
      usePortrait: isMobile,
      startPage: 0,
      drawShadow: true,
      maxShadowOpacity: 0.42,
      flippingTime: 650,
      useMouseEvents: true,        // <-- Mobile touch aur desktop mouse dono ke liye true zaroori hai
      mobileScrollSupport: false,  // <-- Fullscreen viewer mein swipe ko scroll se hijack hone se rokta hai
      swipeDistance: 20,
      clickEventForward: false,
      disableFlipByClick: false,
      startZIndex: 10,
      autoSize: false,
    });

    pageFlip.loadFromHTML(bookEl.querySelectorAll("div"));

    pageFlip.on("flip", (e) => {
      const pageIndex = Number(e.data || 0);
      playFlipSound();
      window.dispatchEvent(new CustomEvent("jasprFlipChange", { detail: pageIndex }));
    });

    window._pageFlipInstance = pageFlip;
  } catch (err) {
    console.error("FlipBook Init Error:", err);
  }
};

window.flipNextBookPage = function () {
  window.unlockFlipAudio();
  if (window._pageFlipInstance) {
    window._pageFlipInstance.flipNext();
  }
};

window.flipPrevBookPage = function () {
  window.unlockFlipAudio();
  if (window._pageFlipInstance) {
    window._pageFlipInstance.flipPrev();
  }
};

window.turnToBookPage = function (index) {
  window.unlockFlipAudio();
  if (window._pageFlipInstance) {
    window._pageFlipInstance.turnToPage(Number(index));
  }
};