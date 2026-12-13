# Seed data

`orders.json` holds the demo merchant (MC-0002, Iphone Store) and 60 orders. It is the single
source for Firestore (`seed_firestore.ts`) and for the Postman mock examples (`build_postman.ts`).

- 13 statuses: 16 delivered, 6 confirmed, 5 in transit, 4 pickup rider assigned, 4 out for delivery,
  4 cancelled, 3 each of draft, picked up, at origin warehouse, at destination warehouse,
  failed to deliver, rescheduled and partially delivered.
- 44 customer towns across all 9 provinces, from Jaffna to Hambantota and Mannar to Batticaloa.
- 43 orders that have left the merchant carry `tracking`: a road-following route (12 to 60 points)
  from the Colombo 03 pickup through Colombo Central Hub and the regional hub to the customer,
  checkpoints, the rider's current position and an ETA. Orders not yet picked up have no tracking
  (the API returns 404 for them).
- History and invoices are newest first. Money is LKR in cents. Times are UTC.
- Names, emails (example.com) and phone numbers are fictional.

Open `seed-map-preview.html` in a browser to see every route on a map.

## Run

```bash
npm install
cp .env.example .env        # then fill in your values
npm run seed                # creates accounts, claims, users/, orders/, remarks
npm run seed:reset          # same, and clears status events and notifications from testing
npm run postman             # writes postman/merchant-api.postman_collection.json
```

## Regenerate

```bash
python generate_orders.py                                   # timestamps relative to now
SEED_NOW=2026-12-13T02:30:00Z python generate_orders.py     # reproduces the committed file
```

Regenerate the day before the demo so recent orders look recent, then run `npm run seed`
and rebuild the Postman collection.
