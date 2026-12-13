"""Regenerates orders.json (60 demo orders). Run: python generate_orders.py
Same seed gives the same data. Names, emails and phone numbers are fictional."""
import os
import json, math, random, heapq
from datetime import datetime, timedelta, timezone
random.seed(20261213)
UTC=timezone.utc
# Timestamps are placed relative to NOW. Regenerate before a demo so recent orders look recent.
# Set SEED_NOW=2026-12-13T02:30:00Z to reproduce the shipped file exactly.
NOW=datetime.fromisoformat(os.environ['SEED_NOW'].replace('Z','+00:00')) if os.environ.get('SEED_NOW') else datetime.now(UTC).replace(microsecond=0)

# ---------- road graph (approximate A-road network) ----------
N={
 'HUB_COL':(6.9606,79.8820),'Colombo 01':(6.9344,79.8428),'Colombo 03':(6.9110,79.8510),'Colombo 07':(6.9061,79.8656),
 'Dehiwala':(6.8511,79.8653),'Moratuwa':(6.7730,79.8816),'Nugegoda':(6.8649,79.8997),'Maharagama':(6.8480,79.9265),
 'Battaramulla':(6.8990,79.9180),'Kadawatha':(7.0013,79.9531),'Ja-Ela':(7.0744,79.8919),'Negombo':(7.2083,79.8358),
 'Gampaha':(7.0873,80.0144),'Panadura':(6.7132,79.9026),'Kalutara':(6.5854,79.9607),'Bentota':(6.4210,80.0000),
 'Hikkaduwa':(6.1395,80.1063),'Galle':(6.0535,80.2210),'Matara':(5.9549,80.5550),'Tangalle':(6.0240,80.7941),
 'Hambantota':(6.1241,81.1185),'Nittambuwa':(7.1442,80.0956),'Warakapola':(7.2273,80.1977),'Ambepussa':(7.2500,80.1700),
 'Kegalle':(7.2513,80.3464),'Mawanella':(7.2520,80.4462),'Peradeniya':(7.2690,80.5940),'Kandy':(7.2906,80.6337),
 'Gampola':(7.1643,80.5696),'Nuwara Eliya':(6.9497,80.7891),'Welimada':(6.9040,80.9130),'Bandarawela':(6.8259,80.9982),
 'Haputale':(6.7680,80.9580),'Badulla':(6.9934,81.0550),'Monaragala':(6.8728,81.3507),'Ampara':(7.2975,81.6820),
 'Batticaloa':(7.7310,81.6747),'Avissawella':(6.9543,80.2046),'Ratnapura':(6.6828,80.3992),'Balangoda':(6.6470,80.7030),
 'Embilipitiya':(6.3439,80.8489),'Kurunegala':(7.4863,80.3647),'Galewela':(7.7570,80.5680),'Matale':(7.4675,80.6234),
 'Dambulla':(7.8742,80.6511),'Habarana':(8.0400,80.7500),'Trincomalee':(8.5874,81.2152),'Polonnaruwa':(7.9403,81.0188),
 'Welikanda':(7.9500,81.2500),'Kekirawa':(8.0396,80.5980),'Anuradhapura':(8.3114,80.4037),'Medawachchiya':(8.5396,80.4941),
 'Vavuniya':(8.7514,80.4971),'Kilinochchi':(9.3803,80.3770),'Jaffna':(9.6615,80.0255),'Mannar':(8.9810,79.9044),
 'Chilaw':(7.5758,79.7953),'Puttalam':(8.0362,79.8283),
}
E=[('HUB_COL','Colombo 01'),('Colombo 01','Colombo 03'),('Colombo 03','Colombo 07'),('Colombo 03','Dehiwala'),('Colombo 07','Nugegoda'),
 ('Dehiwala','Moratuwa'),('Moratuwa','Panadura'),('Panadura','Kalutara'),('Kalutara','Bentota'),('Bentota','Hikkaduwa'),('Hikkaduwa','Galle'),
 ('Galle','Matara'),('Matara','Tangalle'),('Tangalle','Hambantota'),('Nugegoda','Maharagama'),('Colombo 07','Battaramulla'),
 ('HUB_COL','Kadawatha'),('HUB_COL','Ja-Ela'),('Ja-Ela','Negombo'),('Kadawatha','Gampaha'),('Kadawatha','Nittambuwa'),
 ('Nittambuwa','Warakapola'),('Warakapola','Ambepussa'),('Ambepussa','Kegalle'),('Kegalle','Mawanella'),('Mawanella','Peradeniya'),
 ('Peradeniya','Kandy'),('Peradeniya','Gampola'),('Gampola','Nuwara Eliya'),('Nuwara Eliya','Welimada'),('Welimada','Bandarawela'),
 ('Bandarawela','Badulla'),('Bandarawela','Haputale'),('Haputale','Balangoda'),('Badulla','Monaragala'),('Monaragala','Ampara'),
 ('Ampara','Batticaloa'),('Maharagama','Avissawella'),('Avissawella','Ratnapura'),('Ratnapura','Balangoda'),('Ratnapura','Embilipitiya'),
 ('Embilipitiya','Hambantota'),('Ambepussa','Kurunegala'),('Kurunegala','Galewela'),('Galewela','Dambulla'),('Kandy','Matale'),
 ('Matale','Dambulla'),('Dambulla','Habarana'),('Habarana','Trincomalee'),('Habarana','Polonnaruwa'),('Polonnaruwa','Welikanda'),
 ('Welikanda','Batticaloa'),('Dambulla','Kekirawa'),('Kekirawa','Anuradhapura'),('Anuradhapura','Medawachchiya'),
 ('Medawachchiya','Vavuniya'),('Vavuniya','Kilinochchi'),('Kilinochchi','Jaffna'),('Medawachchiya','Mannar'),
 ('Negombo','Chilaw'),('Chilaw','Puttalam'),('Puttalam','Anuradhapura'),('Kurunegala','Puttalam'),('Battaramulla','Kadawatha'),
 ('Monaragala','Embilipitiya'),
]
def hav(a,b):
    R=6371; la1,lo1=map(math.radians,a); la2,lo2=map(math.radians,b)
    h=math.sin((la2-la1)/2)**2+math.cos(la1)*math.cos(la2)*math.sin((lo2-lo1)/2)**2
    return 2*R*math.asin(math.sqrt(h))
G={k:[] for k in N}
for a,b in E:
    d=hav(N[a],N[b]); G[a].append((b,d)); G[b].append((a,d))
def path(s,t):
    dist={s:0}; prev={}; pq=[(0,s)]
    while pq:
        d,u=heapq.heappop(pq)
        if u==t: break
        if d>dist[u]: continue
        for v,w in G[u]:
            nd=d+w
            if nd<dist.get(v,1e18): dist[v]=nd; prev[v]=u; heapq.heappush(pq,(nd,v))
    p=[t]
    while p[-1]!=s: p.append(prev[p[-1]])
    return p[::-1]

def wiggle_segment(a,b,seed):
    """Points from a to b with a gentle road-like bend."""
    rnd=random.Random(seed)
    d=hav(a,b); n=max(2,int(d/4))
    amp=min(0.012, d/900)*rnd.choice([-1,1])*rnd.uniform(0.5,1)
    pts=[]
    for i in range(n):
        t=i/n
        lat=a[0]+(b[0]-a[0])*t; lng=a[1]+(b[1]-a[1])*t
        off=amp*math.sin(math.pi*t)+0.002*math.sin(6*math.pi*t+rnd.random())*min(1,d/20)
        # perpendicular offset
        dx=b[1]-a[1]; dy=b[0]-a[0]; L=math.hypot(dx,dy) or 1
        lat+=off*dx/L; lng-=off*dy/L
        pts.append((lat,lng))
    return pts
def build_route(waypoints,seed):
    pts=[]
    for i in range(len(waypoints)-1):
        pts+=wiggle_segment(waypoints[i],waypoints[i+1],seed*100+i)
    pts.append(waypoints[-1])
    # resample to <=60 points, keep >=12
    if len(pts)>60:
        step=(len(pts)-1)/59; pts=[pts[round(i*step)] for i in range(60)]
    while len(pts)<12:
        new=[pts[0]]
        for i in range(1,len(pts)):
            a,b=pts[i-1],pts[i]; new+= [((a[0]+b[0])/2,(a[1]+b[1])/2), b]
        pts=new
    return pts
def route_len(pts): return sum(hav(pts[i],pts[i+1]) for i in range(len(pts)-1))
def point_at(pts,frac):
    total=route_len(pts); target=total*frac; acc=0
    for i in range(len(pts)-1):
        seg=hav(pts[i],pts[i+1])
        if acc+seg>=target:
            t=(target-acc)/seg if seg else 0
            return (pts[i][0]+(pts[i+1][0]-pts[i][0])*t, pts[i][1]+(pts[i+1][1]-pts[i][1])*t)
        acc+=seg
    return pts[-1]

# ---------- warehouses ----------
WH={ 'Colombo Central Hub':'HUB_COL','Negombo Hub':'Negombo','Kandy Hub':'Kandy','Kurunegala Hub':'Kurunegala','Galle Hub':'Galle',
 'Matara Hub':'Matara','Ratnapura Hub':'Ratnapura','Badulla Hub':'Badulla','Anuradhapura Hub':'Anuradhapura','Jaffna Hub':'Jaffna',
 'Trincomalee Hub':'Trincomalee','Batticaloa Hub':'Batticaloa','Hambantota Hub':'Hambantota','Nuwara Eliya Hub':'Nuwara Eliya'}
# destination city -> (graph node near it, warehouse)
CITY={
 'Colombo 01':('Colombo 01','Colombo Central Hub'),'Colombo 03':('Colombo 03','Colombo Central Hub'),'Colombo 07':('Colombo 07','Colombo Central Hub'),
 'Dehiwala':('Dehiwala','Colombo Central Hub'),'Nugegoda':('Nugegoda','Colombo Central Hub'),'Maharagama':('Maharagama','Colombo Central Hub'),
 'Battaramulla':('Battaramulla','Colombo Central Hub'),'Kadawatha':('Kadawatha','Colombo Central Hub'),'Moratuwa':('Moratuwa','Colombo Central Hub'),
 'Panadura':('Panadura','Colombo Central Hub'),'Negombo':('Negombo','Negombo Hub'),'Gampaha':('Gampaha','Negombo Hub'),'Ja-Ela':('Ja-Ela','Negombo Hub'),
 'Chilaw':('Chilaw','Negombo Hub'),'Puttalam':('Puttalam','Kurunegala Hub'),'Kalutara':('Kalutara','Galle Hub'),
 'Kandy':('Kandy','Kandy Hub'),'Peradeniya':('Peradeniya','Kandy Hub'),'Matale':('Matale','Kandy Hub'),'Kegalle':('Kegalle','Kandy Hub'),
 'Gampola':('Gampola','Kandy Hub'),'Nuwara Eliya':('Nuwara Eliya','Nuwara Eliya Hub'),'Kurunegala':('Kurunegala','Kurunegala Hub'),
 'Dambulla':('Dambulla','Kurunegala Hub'),'Galle':('Galle','Galle Hub'),'Hikkaduwa':('Hikkaduwa','Galle Hub'),'Matara':('Matara','Matara Hub'),
 'Tangalle':('Tangalle','Matara Hub'),'Hambantota':('Hambantota','Hambantota Hub'),'Embilipitiya':('Embilipitiya','Hambantota Hub'),
 'Ratnapura':('Ratnapura','Ratnapura Hub'),'Balangoda':('Balangoda','Ratnapura Hub'),'Badulla':('Badulla','Badulla Hub'),
 'Bandarawela':('Bandarawela','Badulla Hub'),'Monaragala':('Monaragala','Badulla Hub'),'Anuradhapura':('Anuradhapura','Anuradhapura Hub'),
 'Polonnaruwa':('Polonnaruwa','Trincomalee Hub'),'Vavuniya':('Vavuniya','Jaffna Hub'),'Kilinochchi':('Kilinochchi','Jaffna Hub'),
 'Jaffna':('Jaffna','Jaffna Hub'),'Mannar':('Mannar','Anuradhapura Hub'),'Trincomalee':('Trincomalee','Trincomalee Hub'),
 'Batticaloa':('Batticaloa','Batticaloa Hub'),'Ampara':('Ampara','Batticaloa Hub'),
}
MERCHANT={'id':'MC-0002','code':'MC-0002','name':'Iphone Store','pickupAddress':'280, Duplication Road, Colombo 03',
          'originCity':'Colombo 03','originWarehouse':'Colombo Central Hub','pickupLat':6.9046,'pickupLng':79.8535}

# ---------- people and products ----------
FIRST=['Kasun','Nimali','Tharindu','Dilani','Ruwan','Ishara','Chamara','Sachini','Pradeep','Hiruni','Mohamed','Fathima','Rizwan','Aysha',
 'Suresh','Kavitha','Arun','Priya','Nuwan','Malsha','Dinesh','Anjali','Lahiru','Tharushi','Sajith','Gayani','Ravindu','Shalini','Imran','Nadeesha']
LAST=['Perera','Fernando','Silva','Jayasinghe','Bandara','Wickramasinghe','Rajapaksha','Gunasekara','Dissanayake','Herath','Kumarasinghe',
 'Rathnayake','Senanayake','Nazeer','Farook','Sivakumar','Rajendran','Thevarajah','Mendis','Karunaratne']
RIDERS=['Test 09 Rider','Sampath Kumara','Nalin Priyankara','Mahesh Rathnayake','Kamal Ariyaratne','Ruwan Jayalath','Siva Prakash','Rifkhan Ahamed']
STAFF=[('Demo Admin','Super Admin'),('Hub Operator','Warehouse Staff'),('Dispatch Desk','Operations')]
PRODUCTS=[('iPhone 16 Pro 256GB',38999000,0.45),('iPhone 15 128GB',24999000,0.40),('AirPods Pro (2nd gen)',7499000,0.20),
 ('20W USB-C Power Adapter',699000,0.15),('MagSafe Charger',1199000,0.20),('Silicone Case with MagSafe',599000,0.12),
 ('Tempered Glass Screen Protector',249000,0.08),('USB-C to Lightning Cable 1m',399000,0.10),('Apple Watch SE 44mm',8499000,0.35),
 ('AirTag 4 pack',3299000,0.25),('iPad 10th gen 64GB',15999000,0.85),('Leather Wallet with MagSafe',1499000,0.15)]

STATUS_PATH=['draft','confirmed','pickup_rider_assigned','picked_up','received_origin_warehouse','in_transit',
 'received_destination_warehouse','out_for_delivery']
NOTE={
 'draft':'Order created by merchant','confirmed':'Order confirmed by merchant','pickup_rider_assigned':'Pickup rider {rider} assigned',
 'picked_up':'Parcel picked up from Iphone Store','received_origin_warehouse':'Received at {owh}','in_transit':'Dispatched from {owh} to {dwh}',
 'received_destination_warehouse':'Received at {dwh}','out_for_delivery':'Assigned to destination rider {rider}',
 'delivered':'Delivered. Collected COD Rs. {cod}. Rider: {rider}','partially_delivered':'Partially delivered. Collected COD Rs. {cod}. Rider: {rider}',
 'failed_to_deliver':'Delivery attempt failed: {reason}. Rider: {rider}','rescheduled':'Rescheduled for {when} at customer request',
 'cancelled':'Order cancelled: {reason}'}
LABEL={'draft':'Draft','confirmed':'Confirmed','pickup_rider_assigned':'Pickup rider assigned','picked_up':'Picked up',
 'received_origin_warehouse':'At origin warehouse','in_transit':'In transit','received_destination_warehouse':'At destination warehouse',
 'out_for_delivery':'Out for delivery','delivered':'Delivered','partially_delivered':'Partially delivered','failed_to_deliver':'Failed to deliver',
 'rescheduled':'Rescheduled','cancelled':'Cancelled'}

def seq_for(final):
    if final=='cancelled':
        stop=random.choice(['draft','confirmed','pickup_rider_assigned'])
        return STATUS_PATH[:STATUS_PATH.index(stop)+1]+['cancelled']
    if final in STATUS_PATH: return STATUS_PATH[:STATUS_PATH.index(final)+1]
    base=STATUS_PATH[:]
    if final=='failed_to_deliver': return base+['failed_to_deliver']
    if final=='rescheduled': return base+['failed_to_deliver','rescheduled']
    return base+[final]

# status -> list of destination cities (spread across the island; moving parcels go far)
PLAN={
 'delivered':['Colombo 07','Nugegoda','Kandy','Galle','Negombo','Kurunegala','Jaffna','Matara','Dehiwala','Ratnapura','Anuradhapura','Batticaloa','Battaramulla','Badulla','Kalutara','Trincomalee'],
 'confirmed':['Colombo 03','Maharagama','Kegalle','Hambantota','Chilaw','Vavuniya'],
 'draft':['Moratuwa','Gampaha','Polonnaruwa'],
 'cancelled':['Kadawatha','Panadura','Nuwara Eliya','Mannar'],
 'partially_delivered':['Kandy','Colombo 01','Tangalle'],
 'failed_to_deliver':['Ampara','Monaragala','Puttalam'],
 'rescheduled':['Bandarawela','Matale','Ja-Ela'],
 'pickup_rider_assigned':['Peradeniya','Hikkaduwa','Kilinochchi','Embilipitiya'],
 'picked_up':['Dambulla','Balangoda','Gampola'],
 'received_origin_warehouse':['Jaffna','Trincomalee','Galle'],
 'in_transit':['Jaffna','Batticaloa','Hambantota','Anuradhapura','Badulla'],
 'received_destination_warehouse':['Kandy','Matara','Kurunegala'],
 'out_for_delivery':['Negombo','Nugegoda','Galle','Trincomalee'],
}
assert sum(len(v) for v in PLAN.values())==60

def money(c): return f"{c/100:,.2f}"
def iso(dt): return dt.astimezone(UTC).strftime('%Y-%m-%dT%H:%M:%SZ')

orders=[]; nid=3034; used_names=set()
jobs=[(s,c) for s,cs in PLAN.items() for c in cs]
random.shuffle(jobs)
for idx,(final,city) in enumerate(jobs):
    oid=f"CF{nid:07d}"; nid+=random.randint(3,41)
    seq=seq_for(final)
    # times: walk backwards from a recent last event
    hours=[]
    for s in seq[1:]:
        hours.append({'confirmed':random.uniform(0.2,3),'pickup_rider_assigned':random.uniform(1,5),'picked_up':random.uniform(1,6),
          'received_origin_warehouse':random.uniform(1,4),'in_transit':random.uniform(2,10),'received_destination_warehouse':random.uniform(3,18),
          'out_for_delivery':random.uniform(2,14),'delivered':random.uniform(1,6),'partially_delivered':random.uniform(1,6),
          'failed_to_deliver':random.uniform(1,6),'rescheduled':random.uniform(1,10),'cancelled':random.uniform(1,20)}[s])
    active = final in STATUS_PATH and final!='draft'
    end_gap = random.uniform(0.3,6) if active or final=='draft' else random.uniform(10,24*18)
    last=NOW-timedelta(hours=end_gap)
    created=last-timedelta(hours=sum(hours))
    times=[created]
    for h in hours: times.append(times[-1]+timedelta(hours=h))
    # customer
    while True:
        name=f"{random.choice(FIRST)} {random.choice(LAST)}"
        if name not in used_names: used_names.add(name); break
    node,dwh=CITY[city]; base=N[node]
    clat=base[0]+random.uniform(-0.018,0.018); clng=base[1]+random.uniform(-0.018,0.018)
    street=random.choice(['Temple Road','Station Road','Main Street','Lake Road','Hospital Road','Church Lane','Kandy Road','Galle Road','School Lane','Market Road'])
    cust={'name':('Mr. ' if random.random()<0.5 else 'Ms. ')+name,'address':f"{random.randint(1,420)}, {street}, {city}",'city':city,
          'email':name.lower().replace(' ','.')+f"{random.randint(1,99)}@example.com",'phone':f"07{random.choice('0124678')}000{random.randint(1000,9999)}",
          'destinationCity':city,'destinationWarehouse':dwh,'lat':round(clat,5),'lng':round(clng,5)}
    # items
    k=random.choices([1,2,3],[0.6,0.3,0.1])[0]
    items=[]
    for p in random.sample(PRODUCTS,k):
        q=1 if p[1]>2000000 else random.choice([1,1,2])
        items.append({'name':p[0],'qty':q,'unitPriceCents':p[1]})
    cod=sum(i['qty']*i['unitPriceCents'] for i in items)
    weight=round(sum(i['qty']*next(x[2] for x in PRODUCTS if x[0]==i['name']) for i in items)+0.15,2)
    outstation = dwh!='Colombo Central Hub'
    charge=35000+max(0,math.ceil(weight-1))*8000+(10000 if outstation else 0)
    rider_pick=random.choice(RIDERS); rider_del=random.choice(RIDERS)
    owh=MERCHANT['originWarehouse']
    reason_fail=random.choice(['customer not reachable','address incomplete','customer not at home'])
    collected = cod if final=='delivered' else (cod - items[0]['unitPriceCents']*items[0]['qty'] if final=='partially_delivered' and len(items)>1 else (cod//2 if final=='partially_delivered' else 0))
    history=[]
    for s,t in zip(seq,times):
        actor=STAFF[0] if s in ('draft','confirmed','cancelled') else (('Iphone Store','Merchant') if s in ('draft','confirmed') else random.choice(STAFF))
        if s in ('draft','confirmed'): actor=('Iphone Store','Merchant')
        note=NOTE[s].format(rider=rider_del if s in ('out_for_delivery','delivered','partially_delivered','failed_to_deliver') else rider_pick,
            owh=owh,dwh=dwh,cod=money(collected),reason=reason_fail if s=='failed_to_deliver' else random.choice(['customer changed mind','duplicate order','out of stock']),
            when=(t+timedelta(days=1)).astimezone(timezone(timedelta(hours=5,minutes=30))).strftime('%d %b'))
        history.append({'status':s,'note':note,'actorName':actor[0],'actorRole':actor[1],'createdAt':iso(t)})
    history.reverse()
    # invoices
    invoices=[]
    if final in ('delivered','partially_delivered'):
        net=collected-charge; dt=times[-1]
        age=(NOW-dt).total_seconds()/3600
        steps=[('pending',0)]
        if age>20: steps.append(('approved',random.uniform(16,24)))
        if age>50: steps.append(('deposited',random.uniform(40,50)))
        if age>90: steps.append(('paid',random.uniform(72,90)))
        for st,h in steps:
            invoices.append({'status':st,'amountCents':net,'actorName':'Demo Admin','actorRole':'Super Admin','createdAt':iso(dt+timedelta(hours=h))})
        invoices.reverse()
    # tracking
    tracking=None
    trackable = final not in ('draft','confirmed','pickup_rider_assigned','cancelled')
    if trackable:
        pickup=(MERCHANT['pickupLat'],MERCHANT['pickupLng'])
        hub=N['HUB_COL']; dhub=N[WH[dwh]]
        wps=[pickup,hub]
        if WH[dwh]!='HUB_COL':
            p=path('HUB_COL',WH[dwh]); wps+= [N[x] for x in p[1:]]
        wps.append((clat,clng))
        route=build_route(wps,idx)
        prog={'picked_up':0.01,'received_origin_warehouse':0.04,'in_transit':random.uniform(0.3,0.7),'received_destination_warehouse':0.86,
              'out_for_delivery':random.uniform(0.9,0.97),'delivered':1.0,'partially_delivered':1.0,'failed_to_deliver':random.uniform(0.95,0.99),
              'rescheduled':0.88}[final]
        # checkpoint positions as fractions of route
        L=route_len(route)
        def frac_of(pt):
            best=min(range(len(route)),key=lambda i:hav(route[i],pt))
            return route_len(route[:best+1])/L if best else 0
        f_hub=frac_of(hub); f_dhub=frac_of(dhub) if WH[dwh]!='HUB_COL' else f_hub
        cp_pos={'picked_up':pickup,'received_origin_warehouse':hub,'in_transit':hub,'received_destination_warehouse':dhub,
                'out_for_delivery':dhub,'delivered':(clat,clng),'partially_delivered':(clat,clng),'failed_to_deliver':(clat,clng),'rescheduled':dhub}
        checkpoints=[]
        for s,t in zip(seq,times):
            if s in cp_pos:
                pt=cp_pos[s]; checkpoints.append({'status':s,'label':LABEL[s],'at':iso(t),'lat':round(pt[0],5),'lng':round(pt[1],5)})
        rider_pt=point_at(route,prog)
        remaining=L*(1-prog)
        eta=None if prog>=1 or final in ('failed_to_deliver','rescheduled') else iso(NOW+timedelta(hours=remaining/32+0.5))
        tracking={'routeKm':round(L,1),'route':[{'lat':round(a,5),'lng':round(b,5)} for a,b in route],
          'origin':{'name':'Iphone Store, Colombo 03','lat':pickup[0],'lng':pickup[1]},
          'destination':{'name':cust['address'],'lat':cust['lat'],'lng':cust['lng']},
          'riderProgress':round(prog,3),'riderPosition':{'lat':round(rider_pt[0],5),'lng':round(rider_pt[1],5)},
          'rider':{'name':rider_del if final in ('out_for_delivery','delivered','partially_delivered','failed_to_deliver','rescheduled') else rider_pick},
          'checkpoints':checkpoints[::-1],'eta':eta}
    orders.append({'id':oid,'status':final,'createdAt':iso(created),'updatedAt':iso(times[-1]),
      'codCents':cod,'collectedCents':collected,'deliveryChargeCents':charge,'weightKg':weight,'items':items,
      'merchant':{k:MERCHANT[k] for k in ('name','code','pickupAddress','originCity','originWarehouse')},
      'customer':cust,'history':history,'invoices':invoices,'tracking':tracking,'remarks':[]})

# remarks on 10 orders
RM=[('Customer asked for delivery after 5 pm',['delivery-time']),('Stock sold out for one item, customer informed',['stock']),
 ('Landmark: opposite the Keells supermarket',['address']),('Call before arriving, gate is locked',['address','call-first']),
 ('Customer will pay by card on delivery',['payment']),('Fragile: handle the box with care',['fragile']),
 ('Second delivery attempt requested for tomorrow morning',['delivery-time']),('Customer updated phone number by call',[]),
 ('Package to be handed to the security officer',['address']),('COD amount confirmed with customer',['payment'])]
PEOPLE=[('Mr. John Deo','admin'),('Ms. Emma Deo','admin'),('Iphone Store','merchant')]
for n,o in enumerate(random.sample([o for o in orders if o['status']!='draft'],10)):
    created=datetime.strptime(o['createdAt'],'%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=UTC)
    span=(datetime.strptime(o['updatedAt'],'%Y-%m-%dT%H:%M:%SZ').replace(tzinfo=UTC)-created).total_seconds()
    for j in range(random.choice([2,3])):
        text,tags=random.choice(RM); who=random.choice(PEOPLE)
        t=created+timedelta(seconds=span*random.uniform(0.1,1.0))
        o['remarks'].append({'id':f"{o['id']}-R{j+1}",'text':text,'tags':tags,'authorName':who[0],'authorKind':who[1],
           'createdAt':iso(t),'readByCount':random.randint(0,3)})
    o['remarks'].sort(key=lambda r:r['createdAt'],reverse=True)

orders.sort(key=lambda o:o['createdAt'],reverse=True)
data={'generatedAt':iso(NOW),'note':'Demo data. Names, emails and phone numbers are fictional. Amounts are LKR in cents.',
 'merchant':{k:MERCHANT[k] for k in ('id','code','name','pickupAddress','originCity','originWarehouse')},
 'warehouses':[{'name':k,'lat':N[v][0],'lng':N[v][1]} for k,v in WH.items()],
 'orders':orders}
json.dump(data,open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'orders.json'),'w'),indent=2,ensure_ascii=False)
from collections import Counter
print(Counter(o['status'] for o in orders))
print('tracked',sum(1 for o in orders if o['tracking']),'route pts',min(len(o['tracking']['route']) for o in orders if o['tracking']),max(len(o['tracking']['route']) for o in orders if o['tracking']))
print('cities',len(set(o['customer']['city'] for o in orders)))
print('created range',min(o['createdAt'] for o in orders),max(o['createdAt'] for o in orders))
