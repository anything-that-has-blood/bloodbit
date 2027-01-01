# A server that checks a sale

A game on a phone believes what the shop on the phone tells it, and a changed game says that everything was bought. For a hat in a game for one player that does not matter. When **your server** gives something for money, such as gems in a world
with other players, let it ask [`servers/till`](../servers/till/till.blood) first. The till is optional, and a game without a server needs nothing of it.

- **It protects only what a server gives.** A changed game does not listen to an answer, so a thing that lies in the game itself stays unprotected.
- **The iPhone part has no sender yet.** The till wants the signed transaction of StoreKit 2 (`jwsRepresentation`). The engine still buys with the older StoreKit and does not have it, and it has no call that gives a game the purchase token of Google Play. Until then your own code on the phone must bring the proof.
- **Blood calls its packages `tls` and `jwt` unaudited and not for production.** They check the certificates and the signatures here. Read [what was tried](#what-was-tried) before money depends on it.

## Start it

```sh
sh tools/build.sh till
TILL_APPLE=com.example.coins TILL_GOOGLE=com.example.coins TILL_GOOGLE_KEY=key.json dist/till
```

| Variable | What it does |
| --- | --- |
| `TILL_APPLE` | the bundle ID of the app for iPhones. Without it no sale of Apple counts |
| `TILL_GOOGLE`, `TILL_GOOGLE_KEY` | the package name of the app for Android, and the file with the key of a service account that may see orders. Without both no sale of Google counts |
| `TILL_ADDRESS`, `TILL_PORT` | `127.0.0.1` and `8126` without them |
| `TILL_FOLDER` | the folder with `sales.txt`, `till` without it. One program for each folder |
| `TILL_TESTS` | `yes` also takes purchases for tests, which cost nothing. The answer then ends with `test` |

It speaks plain HTTP, so leave it on `127.0.0.1` beside your server. Only `/apple` must be reached from outside, through a proxy such as Caddy with a certificate. For Google it needs the programs `openssl` and `curl` (Windows has `curl`, and takes `openssl` from Git for Windows): for each question the key or the right to ask lies for a moment in a folder that only the user of the till can read.

**TestFlight and the review of Apple buy in the sandbox** with the same app that players get. With `TILL_TESTS=yes` those purchases work, and everybody with a test account gets things for nothing. Give them only what does no harm.

## Ask it

`POST /sales` with five lines:

```
bloodbit sale 1
shop apple
product gems
player 0123456789abcdef0123456789abcdef
proof eyJhbGciOiJFUzI1NiIs...
```

`shop` is `apple` or `google`. `player` is a key of 32 letters `0-9a-f` that your server has for each player. `proof` is the signed transaction of Apple or the purchase token of Google.

| Answer | What it means |
| --- | --- |
| `200` `yes gems 1 new` | bought, and now it belongs to this player. The number says how many |
| `200` `yes gems 1 known` | the same player asked before. Give it only when you have not yet: your last answer may have been lost |
| `200` `yes club 1 new until 1769904000` | a subscription, and its end in seconds since 1970. `grace` in place of `until`: the payment failed, and the player keeps it until then |
| `200` `no` and a reason | it does not count |
| `422`, `413` | the question has not this form, or is too long |
| `503` | Google does not answer. It is no "no": ask again later |
| `500` | the book cannot be read or written. Nothing counts until somebody looks at it |

## What it checks

| Somebody tries | Why it fails |
| --- | --- |
| changed words, or a signature of their own | ES256 over the whole text, with the key of the first certificate. No other algorithm counts, also not `none` |
| certificates of their own | the third one must be "Apple Root CA - G3", which is in the program. Each one signs the next, and they carry the marks that Apple gives only to those for sales |
| an ended certificate | all three must hold now, and on the day of the signature |
| a sale of another app, or of a cheaper thing | the bundle ID and the product must be yours and the one in the question |
| a purchase for tests | `Sandbox` and test purchases of Google count only with `TILL_TESTS=yes`, and those of Xcode never |
| the sale of a friend | the first player who shows a sale has it, and nobody else gets it, also after a restart |
| a refund, and then the old proof | what the shop said last counts, and the book keeps it |

- **A new phone:** a player who restores must have the same key as before, or the sale belongs to "another player". Keep the key in an account or in the [cloud saves](shipping.md).
- `till.account_of(player)` makes a UUID for the player. A shop that gets it with the purchase (`appAccountToken`, `obfuscatedExternalAccountId`) gives it back, and then nobody else can be first. The engine does not send it yet.
- `till/sales.txt` has a line for each change. Players and purchase tokens stand there only as SHA-256. Make a copy of it with your other data: without it each sale is new again.

**Refunds and subscriptions of Apple:** in App Store Connect, under App Information, App Store Server Notifications, give `https://YOUR-SERVER/apple` as the address for version 2. Apple tells there when money goes back, when a subscription goes on, and when it gives a player more days. The till checks
these letters like a sale. Without them it hears of a refund only when the phone brings a newer proof.

**Google** tells a refund when it is asked, so ask again from time to time for what matters. Subscriptions of Google are not in the till, and neither are those of Apple that do not renew themselves. The game itself cannot sell subscriptions yet.

## What was tried

- **Apple:** the tests make their own root, certificates and papers, and try each line of the table above. In addition the true certificate "G6" of Apple is checked against the true root, and the example of RFC 7515 against the code for ES256. **Not tried:** a true transaction or notification of Apple. The till does not ask Apple whether a certificate was called back (OCSP).
- **Google:** the whole way with a server on this computer, which checks the signature of the service account with `openssl`. **The true Google was never asked.** When it leaves out `refundableQuantity`, the till takes the sale for given back.

The rules come from these pages: [transactions](https://developer.apple.com/documentation/appstoreserverapi/jwstransactiondecodedpayload), [their signature](https://developer.apple.com/documentation/appstoreserverapi/jwsdecodedheader), [notifications](https://developer.apple.com/documentation/appstoreservernotifications/responsebodyv2decodedpayload),
[certificates](https://www.apple.com/certificateauthority/) and [the library of Apple](https://github.com/apple/app-store-server-library-node), and of Google [purchases](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.productsv2), [service accounts](https://developers.google.com/identity/protocols/oauth2/service-account) and [its advice against fraud](https://developer.android.com/google/play/billing/security).
