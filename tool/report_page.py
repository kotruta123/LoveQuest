"""Render the research article and pricing examples for the offline review kit."""

from html import escape

import markdown
from bs4 import BeautifulSoup


def render(source):
    body = BeautifulSoup(
        markdown.markdown(source, extensions=["tables", "toc"]), "html.parser"
    )
    title = escape(body.h1.get_text())
    body.h1.decompose()
    estimate = body.find("h3", id="revenue-is-a-hypothesis")
    labels = (
        ["Games", "9 apps", "Research", "Services", "Next steps"]
        if estimate
        else [escape(heading.get_text()) for heading in body.find_all("h2")]
    )
    for table in body.find_all("table"):
        names = [h.get_text() for h in table.select("thead th")]
        for r in table.select("tbody tr"):
            for n, cell in zip(names, r.select("td")):
                cell["data-name"] = n
    for a in body.find_all("a"):
        if a["href"].startswith("http"):
            a["rel"] = "noreferrer noopener"
            a["target"] = "_blank"
    nav = "".join(
        f'<a href="#{h["id"]}">{label}</a>'
        for h, label in zip(
            body.find_all("h2"),
            labels,
        )
    )
    if body.find("h3", id="what-300-public-reviews-mention"):
        nav += '<a href="#what-300-public-reviews-mention">300 reviews</a>'
    if estimate:
        estimate.insert_after(
            BeautifulSoup(
                """
    <section id="estimate">
    <strong>Explore a monthly equivalent</strong>
    <p>Try your own subscriber counts. Defaults are fictional. The calculation spreads annual payments over 12 months.</p>
    <div class="estimates">
    <label>Monthly couples · $5.99<input id="monthly" type="number" min="0" max="9999999" step="1" value="50"></label>
    <label>Annual couples · $39.99<input id="annual" type="number" min="0" max="9999999" step="1" value="50"></label>
    <label>Assumed fees · %<input id="fees" type="number" min="0" max="100" step="any" value="15"></label>
    <label>Monthly costs · USD<input id="expenses" type="number" min="0" max="99999999" step="any" value="20"></label>
    </div>
    <div class="metrics" role="status"><div>Gross per month<b id="gross"></b></div><div>After assumed costs<b id="net"></b></div></div>
    <p id="fault" role="alert"></p>
    <small>Illustrative estimate in USD. Fees are your own estimate. This excludes refunds, taxes and any costs you leave out. Nothing you enter is stored or sent.</small>
    </section>
    """,
                "html.parser",
            )
        )
        nav += '<a href="#estimate">Pricing calculator</a>'
    html = (
        """<!doctype html><html lang="en"><head>
    <meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
    <meta name="referrer" content="no-referrer"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; font-src 'self'; base-uri 'none'">
    <title>HugShuffle · PAGE_HEADING</title>
    <style>
    @font-face{font-family:N;src:url(fonts/Nunito400.ttf)}@font-face{font-family:N;src:url(fonts/Nunito800.ttf);font-weight:700}
    *{box-sizing:border-box}
    html{scroll-padding-top:18px}body{font:17px/1.55 N,system-ui,sans-serif;color:#36253e;margin:auto;max-width:1010px;padding:clamp(14px,3vw,36px);background:#fffaf8}
    a{color:#98224c;font-weight:bold;text-underline-offset:.18em}a:focus-visible,input:focus-visible{outline:3px solid #602cc5;outline-offset:2px}
    header{padding:clamp(20px,4vw,40px);border-radius:30px;display:grid;grid-template-columns:1fr 28%;align-items:center;gap:5px;background:linear-gradient(125deg,#fce0ec,#e7defe)}
    main img{max-width:100%;height:auto}header img{width:100%}header strong{color:#902253}
    h1,h2,h3{letter-spacing:-.025em;line-height:1.18}h1{font-size:clamp(29px,4.7vw,50px);margin:8px 0 18px}
    h2{font-size:clamp(23px,3vw,32px);margin:46px 0 14px;border-top:1px solid #e7d8e4;padding-top:22px}
    h3{font-size:22px;margin:34px 0 12px}
    nav{display:flex;flex-wrap:wrap;gap:8px}nav a{background:white;padding:8px 15px;border-radius:22px;text-decoration:none;font-size:16px}nav a:hover{color:white;background:#97224c}
    p,li{max-width:810px}ul,ol{padding-left:24px}li{padding-left:4px;margin-bottom:16px}
    table{font-size:16px;width:100%;border-collapse:separate;border-spacing:0 8px}
    th{text-align:left;color:#614957;font-size:15px}
    td,th{padding:12px 16px;vertical-align:top}
    td{background:white;border-top:1px solid #eedfe7;border-bottom:1px solid #eedfe7}
    td:first-child{width:22%;border-left:1px solid #eedfe7;border-radius:17px 0 0 17px;font-weight:700}
    td:last-child{border-right:1px solid #eedfe7;border-radius:0 17px 17px 0}
    #estimate{background:#e1f5ed;padding:20px;border-radius:22px}
    .estimates,.metrics{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}
    input,label{width:100%;min-width:0}label{font-size:15px;font-weight:700}
    input{display:block;padding:10px 12px;border-radius:14px;font:inherit;font-size:17px;border:1px solid #548478;margin-top:6px}
    .metrics{grid-template-columns:1fr 1fr;margin:12px 0;background:#194f49;color:white;padding:14px 18px;border-radius:16px}
    b{font-size:clamp(20px,3vw,27px);display:block;overflow-wrap:anywhere}
    #fault{color:#98224c;font-weight:700}
    footer{padding:20px 0 30px}
    @media(max-width:820px){
    header{display:block}header img{display:none}
    table,tbody,tr,td{display:block}thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(99%)}
    tr{margin-bottom:12px;border:1px solid #eddde8;border-radius:17px;overflow:hidden;background:#fff}
    td,td:first-child,td:last-child{width:auto;border:0;border-radius:0;padding:10px 14px}
    td:first-child{background:#fce6f0;font-weight:700;font-size:18px}
    td:not(:first-child)::before{content:attr(data-name);display:block;font-size:14px;color:#6c4762;font-weight:bold;margin-bottom:3px}
    .estimates{grid-template-columns:1fr 1fr}label{display:flex;flex-direction:column;justify-content:space-between}
    .metrics{grid-template-columns:1fr}
    }
    @media print{header img,nav,footer{display:none}tr,li,#estimate{break-inside:avoid}body{font-size:11pt}}
    </style></head><body id="top"><header><div><strong>HugShuffle · Field notes</strong>
    <h1>PAGE_HEADING</h1>
    <nav>"""
        + nav
        + """</nav></div><img src="assets/pair.png" alt=""></header><main>"""
        + str(body)
        + """</main>
    <footer><a href="#top">Back to top ↑</a> · <a href="communication.html">Chat and maps</a> · <a href="games.html">Game design</a> · <a href="rooms.html">Room guide</a> · <a href="index.html">Game screenshots</a> · <a href="tool/release_review.html">Release checklist</a></footer>
    <script>
    const get=id=>document.getElementById(id);
    const usd=new Intl.NumberFormat('en-US',{style:'currency',currency:'USD'});
    const fields=Array.from(document.querySelectorAll('input'));
    function calculate(){
    const ok=fields.every(n=>Number.isFinite(n.valueAsNumber)&&n.checkValidity());
    const [monthly,annual,fee,cost]=fields.map(n=>n.valueAsNumber);
    const gross=monthly*5.99+annual*39.99/12;
    get('gross').textContent=ok?usd.format(gross):'—';
    get('net').textContent=ok?usd.format(gross*(1-fee/100)-cost):'—';
    get('fault').textContent=ok?'':'Use whole numbers for couples, fees from 0 to 100 and nonnegative costs.';
    }
    fields.forEach(n=>n.addEventListener('input',calculate)); calculate();
    </script></body></html>"""
    )
    if not estimate:
        html = html.split("<script>", 1)[0] + "</body></html>"
    return html.replace("PAGE_HEADING", title)
