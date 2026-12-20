#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Fills docs/site/meltemi-astrophotography from the page frame of another Meltemi Apps page: site.py <folder of that page>"""
import pathlib, re, sys
src = pathlib.Path(sys.argv[1]); out = pathlib.Path(__file__).parent.parent / "docs/site/meltemi-astrophotography"
N, S = "Meltemi Astrophotography", "meltemi-astrophotography"
GH = '<a href="https://github.com/meltemiapps/meltemi-astrophotography">GitHub</a>'
def sec(items): return "\n".join(f"  <h3>{h}</h3>\n  <p>{p}</p>" for h, p in items)
home = f'''<main class="wrap">
<section class="hero">
  <img src="https://meltemiapps.co.uk/{S}/icon.png" width="88" height="88" alt="" style="display:block;border-radius:22px;margin-bottom:22px">
  <div class="eyebrow">{N}</div>
  <h1>{N}</h1>
  <p class="lede">Know when tonight is truly dark. A planner for people who photograph the night sky, for iPhone, iPad and Apple Watch.</p>
</section>
<section class="doc" style="padding-top:0">
''' + sec([
 ("Tonight on one chart", "Twilight, full darkness, the Moon and the Milky Way core, with the best hours picked out, for any place you choose."),
 ("A map of dark places", "Use your own position, choose a dark-sky place in Wales, Scotland, La Palma or the Cyclades, or drop a pin. The app estimates how dark it is on the Bortle scale."),
 ("Alarms that follow the sky", "Be reminded when twilight ends, when the Milky Way core rises, or when it is time to align the mount or check the dew heater."),
 ("Field guide and gear guide", "Shutter times by the NPF and 500 rules, the dew point, advice on conditions, a packing list, and cameras, lenses, telescopes and mounts for every level."),
 ("Short theory lessons", "Exposure, calibration frames, image scale, polar alignment and guiding, and stacking. They work without a connection."),
 ("Red light mode, widgets and Apple Watch", "Dim red screens keep your eyes used to the dark. Widgets, a Live Activity and the watch app keep tonight's times in view."),
 ("Free, open source and private", f"No account, no analytics, no adverts, no tracking and no in-app purchases. The app is free software under the GNU GPL version 3. The source is on {GH}."),
]) + f'''
  <p class="links" style="margin-top:28px"><a href="https://meltemiapps.co.uk/{S}/privacy/">Privacy policy</a><a href="https://meltemiapps.co.uk/{S}/support/">Support</a></p>
</section>
</main>'''
old = (src / "privacy/index.html").read_text()
who = re.search(r"<h3>Who we are</h3>\s*<p>(.*?)</p>", old, re.S).group(1).replace("PrismDrop", N)
privacy = f'''<main class="wrap doc">
  <div class="eyebrow">{N}</div>
  <h1>Privacy policy</h1>
  <p class="meta">Last updated 20 December 2026</p>
  <div class="summary"><p><strong>In short:</strong> {N} does not collect or share any personal data. There are no accounts, no analytics, no advertising and no tracking.</p></div>

''' + sec([
 ("Who we are", who),
 ("Information we collect", "None. We have no servers that receive data from the app."),
 ("Your location", "The app reads your position only after you tap \"My location\" and allow it, and only while the app is open. It is used on your device to work out twilight, the Moon and the Milky Way. It is never sent to us. You can use the app without it by choosing a place or dropping a pin."),
 ("Information kept on your device", "The place you choose, your alarms, your packing list and your settings are stored on your device. Your device backup may include them. Deleting the app deletes them from the device."),
 ("Apple Watch", "If you use the watch app, your iPhone and watch exchange the chosen place, your alarms and the red light setting directly, through Apple's system."),
 ("Map and network", "The map is Apple Maps, so Apple receives the area you look at, under Apple's own privacy policy. The app makes no other connections. The links in Settings open your browser."),
 ("Analytics, advertising and tracking", "The app contains no analytics, advertising or tracking software and no third-party code."),
 ("Purchases", "The app is free and has no in-app purchases."),
 ("Children", "The app collects no personal data from anyone, including children under 13."),
 ("Your rights", "Because we hold no personal data about you, there is nothing for us to access, correct or delete. If you have any question about your data protection rights under UK or EU law, contact us and we will reply within 30 days."),
 ("Changes to this policy", "If this policy changes, we will update this page and the date above."),
]) + "\n</main>"
faq = [
 ("How dark will my place be?", "The Bortle class is an estimate from the distance to large cities. Villages and local lamps are not counted, so check the place yourself before a long trip."),
 ("How accurate are the times?", "Expect them to be right within about a minute for a flat horizon. Mountains, weather and haze are not included."),
 ("Why is the Milky Way core not visible tonight?", "The core has to be at least 5 degrees up in full darkness. From northern mid-latitudes that happens from about March to September."),
 ("My alarm was quiet. Why?", "Alarms are notifications, so silent mode, Focus and low volume can keep them quiet. Check that notifications are allowed for Meltemi Astro in the Settings app. Nightly alarms are planned one week ahead, so open the app once a week."),
 ("Does it show the weather?", "No. The app does not load weather data. Check a forecast for cloud before you travel."),
 ("Does it need the internet or an account?", "There is no account. Only the map needs a connection."),
 ("How do I turn on red light mode?", "Tap the eye at the top of the screen. The widgets and the watch app turn red as well."),
 ("How do I add the widgets?", "Touch and hold the Home Screen or Lock Screen, choose to add a widget and search for Meltemi Astro."),
 ("Is it free?", "Yes. Everything is included, and there are no in-app purchases or adverts."),
 ("How do I report a bug?", "Email us with your device model, your iOS version and what happened. A screenshot helps."),
]
support = f'''<main class="wrap doc">
  <div class="eyebrow">{N}</div>
  <h1>Support</h1>
  <p class="meta">Version 1.0 · iPhone, iPad and Apple Watch</p>

  <p class="meta">Seller: Evangelos Neroladakis · Contact: <a href="mailto:support@meltemiapps.co.uk">support@meltemiapps.co.uk</a></p>
  <div class="contact">
    <strong>Need help or have a suggestion?</strong>
    <p style="color:var(--muted);margin:4px 0 0">Email us and we will reply within two working days.</p>
    <a class="btn" href="mailto:support@meltemiapps.co.uk?subject=Meltemi%20Astrophotography%20support">Email support@<wbr>meltemiapps.co.uk</a>
  </div>

  <h2>Frequently asked questions</h2>
''' + "\n".join(f"  <details><summary>{q}</summary><p>{a}</p></details>" for q, a in faq) + "\n</main>"
desc = {"": "a planner for night sky photography on iPhone, iPad and Apple Watch. Darkness, Moon and Milky Way times, alarms and guides. Free and private.",
        "privacy/": "privacy policy. The app collects no personal data.", "support/": "support and frequently asked questions."}
for p, main in (("", home), ("privacy/", privacy), ("support/", support)):
    t = (src / p / "index.html").read_text()
    t = re.sub(r"<main.*?</main>", lambda m: main, t, flags=re.S)
    t = re.sub(r'(<meta name="description" content=")[^"]*', lambda m: m.group(1) + f"{N}: {desc[p]}", t)
    t = t.replace("All rights reserved. PrismDrop is sold", f"{N} is published")
    t = t.replace("PrismDrop", N).replace("prismdrop", S)
    (out / p).mkdir(parents=True, exist_ok=True); (out / p / "index.html").write_text(t)
