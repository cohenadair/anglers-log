// Sends phones from an app's website to their store. ?src=<where the link is>
// (e.g. ig_bio) tags the install in App Store Connect (Analytics > Campaigns)
// and the Play Console (UTM-tagged traffic). Desktops and search bots stay on
// the page.
//
// Shared by the app websites: edit this file, not the copy in a site's public
// folder, which "firebase deploy" overwrites with this one.
//
// Load it in <head>, without defer or async:
//   <script src="/store-redirect.js" data-app-store-id="..."
//     data-play-package="..." data-utm-source="example.com"></script>
// Add data-require-src to redirect only links that have ?src=.
(function () {
	var APP_STORE_PROVIDER_TOKEN = "117133518";
	var config = document.currentScript.dataset;
	var ua = navigator.userAgent;
	if (/bot|crawl|spider|slurp|facebookexternalhit|preview/i.test(ua)) {
		return;
	}
	var ios = /iPhone|iPad|iPod/i.test(ua) ||
		(/Macintosh/i.test(ua) && navigator.maxTouchPoints > 1);
	var android = /Android/i.test(ua);
	if (!ios && !android) {
		return;
	}
	// Letters, numbers, "_" and "-" only, so nothing odd ends up in a URL.
	var src = (new URLSearchParams(window.location.search).get("src") || "")
		.replace(/[^A-Za-z0-9_-]/g, "").substring(0, 60);
	if (!src && config.requireSrc !== undefined) {
		return;
	}
	src = src || "web";
	if (ios) {
		window.location.replace("https://apps.apple.com/app/id" + config.appStoreId +
			"?pt=" + APP_STORE_PROVIDER_TOKEN + "&ct=" + src + "&mt=8");
	} else {
		var referrer = "utm_source=" + config.utmSource + "&utm_medium=" +
			src.split(/[_-]/)[0] + "&utm_campaign=" + src;
		window.location.replace("https://play.google.com/store/apps/details?id=" +
			config.playPackage + "&referrer=" + encodeURIComponent(referrer));
	}
})();
