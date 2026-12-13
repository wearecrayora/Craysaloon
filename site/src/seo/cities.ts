// Cities with a page at /salon-app/<slug>.
//
// Cray Salon works anywhere in India: it is an app and an online application,
// and nobody has to visit. A city page exists so that an owner who searches
// "salon app in <city>" finds an honest answer, with what is actually local to
// them: their state's busy festival seasons, the languages their customers
// use, and what changes for a salon in a big metro or a smaller town.
//
// What these pages never say: that a named salon in the city uses Cray Salon
// (which salons use it is theirs to tell, RULES 2), that Crayora has an office
// there, or that the app speaks a language it does not (en, hi, hi_Latn only).

export type Tier = 1 | 2 | 3; // 1 a metro, 2 a large city or capital, 3 a smaller city
/** How at home the city's customers usually are in Hindi, which the app speaks. */
export type Hindi = 'yes' | 'some' | 'no';

export interface StateInfo {
  name: string;
  slug: string;
  /** The seasons when salons there are busiest, most famous first. */
  festivals: string[];
  hindi: Hindi;
}

export interface City {
  slug: string;
  name: string;
  state: StateInfo;
  tier: Tier;
  /** The city's other name, when it was renamed recently. */
  aka?: string;
  /** A few well-known neighbourhoods, for the metros only. */
  areas?: string[];
}

const S = (name: string, festivals: string[], hindi: Hindi): StateInfo => ({
  name,
  slug: name.toLowerCase().replace(/&/g, 'and').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, ''),
  festivals,
  hindi,
});

export const STATES = {
  AP: S('Andhra Pradesh', ['Sankranti', 'Ugadi', 'Dasara'], 'no'),
  AR: S('Arunachal Pradesh', ['Losar', 'Christmas'], 'some'),
  AS: S('Assam', ['Bihu', 'Durga Puja', 'Diwali'], 'some'),
  BR: S('Bihar', ['Chhath', 'Diwali', 'Holi'], 'yes'),
  CG: S('Chhattisgarh', ['Diwali', 'Navratri', 'Holi'], 'yes'),
  CH: S('Chandigarh', ['Karva Chauth', 'Lohri', 'Diwali'], 'yes'),
  DL: S('Delhi', ['Diwali', 'Karva Chauth', 'Eid'], 'yes'),
  GA: S('Goa', ['Christmas', 'Ganesh Chaturthi', 'Diwali'], 'some'),
  GJ: S('Gujarat', ['Navratri', 'Diwali', 'Uttarayan'], 'some'),
  HP: S('Himachal Pradesh', ['Diwali', 'Dussehra', 'Holi'], 'yes'),
  HR: S('Haryana', ['Karva Chauth', 'Teej', 'Diwali'], 'yes'),
  JH: S('Jharkhand', ['Chhath', 'Durga Puja', 'Diwali'], 'yes'),
  JK: S('Jammu and Kashmir', ['Eid', 'Diwali', 'Navratri'], 'some'),
  KA: S('Karnataka', ['Ugadi', 'Dasara', 'Deepavali'], 'no'),
  LA: S('Ladakh', ['Losar', 'Hemis Festival'], 'some'),
  KL: S('Kerala', ['Onam', 'Vishu', 'Christmas'], 'no'),
  MH: S('Maharashtra', ['Ganesh Chaturthi', 'Diwali', 'Gudi Padwa'], 'some'),
  ML: S('Meghalaya', ['Christmas', 'New Year'], 'no'),
  MN: S('Manipur', ['Yaoshang', 'Christmas'], 'no'),
  MP: S('Madhya Pradesh', ['Diwali', 'Navratri', 'Holi'], 'yes'),
  MZ: S('Mizoram', ['Christmas', 'Chapchar Kut'], 'no'),
  NL: S('Nagaland', ['Hornbill Festival', 'Christmas'], 'no'),
  OD: S('Odisha', ['Durga Puja', 'Raja', 'Diwali'], 'some'),
  PB: S('Punjab', ['Karva Chauth', 'Lohri', 'Baisakhi'], 'some'),
  PY: S('Puducherry', ['Pongal', 'Deepavali', 'Christmas'], 'no'),
  RJ: S('Rajasthan', ['Teej', 'Gangaur', 'Diwali'], 'yes'),
  SK: S('Sikkim', ['Losar', 'Dasain'], 'some'),
  TG: S('Telangana', ['Bathukamma', 'Sankranti', 'Ugadi'], 'some'),
  TN: S('Tamil Nadu', ['Pongal', 'Deepavali'], 'no'),
  TR: S('Tripura', ['Durga Puja', 'Diwali'], 'some'),
  UK: S('Uttarakhand', ['Diwali', 'Holi', 'Karva Chauth'], 'yes'),
  UP: S('Uttar Pradesh', ['Diwali', 'Karva Chauth', 'Holi', 'Eid'], 'yes'),
  WB: S('West Bengal', ['Durga Puja', 'Poila Baishakh', 'Diwali'], 'some'),
} satisfies Record<string, StateInfo>;

type K = keyof typeof STATES;
const c = (slug: string, name: string, st: K, tier: Tier, extra: Partial<City> = {}): City => ({
  slug,
  name,
  state: STATES[st],
  tier,
  ...extra,
});

export const CITIES: City[] = [
  // Metros
  c('delhi', 'Delhi', 'DL', 1, { areas: ['South Delhi', 'Lajpat Nagar', 'Rajouri Garden', 'Dwarka', 'Rohini', 'Karol Bagh'] }),
  c('mumbai', 'Mumbai', 'MH', 1, { areas: ['Andheri', 'Bandra', 'Borivali', 'Dadar', 'Powai', 'Malad'] }),
  c('bengaluru', 'Bengaluru', 'KA', 1, { aka: 'Bangalore', areas: ['Koramangala', 'Indiranagar', 'HSR Layout', 'Whitefield', 'Jayanagar', 'Malleshwaram'] }),
  c('chennai', 'Chennai', 'TN', 1, { areas: ['T. Nagar', 'Anna Nagar', 'Adyar', 'Velachery', 'Mylapore', 'OMR'] }),
  c('kolkata', 'Kolkata', 'WB', 1, { areas: ['Salt Lake', 'Park Street', 'Gariahat', 'New Town', 'Behala', 'Ballygunge'] }),
  c('hyderabad', 'Hyderabad', 'TG', 1, { areas: ['Banjara Hills', 'Jubilee Hills', 'Gachibowli', 'Kukatpally', 'Madhapur', 'Ameerpet'] }),
  c('pune', 'Pune', 'MH', 1, { areas: ['Kothrud', 'Baner', 'Viman Nagar', 'Hadapsar', 'Aundh', 'Wakad'] }),
  c('ahmedabad', 'Ahmedabad', 'GJ', 1, { areas: ['Satellite', 'Navrangpura', 'Bodakdev', 'Maninagar', 'Vastrapur', 'Prahlad Nagar'] }),

  // Andhra Pradesh
  c('visakhapatnam', 'Visakhapatnam', 'AP', 2, { aka: 'Vizag' }),
  c('vijayawada', 'Vijayawada', 'AP', 2),
  c('guntur', 'Guntur', 'AP', 3),
  c('nellore', 'Nellore', 'AP', 3),
  c('tirupati', 'Tirupati', 'AP', 3),
  c('kurnool', 'Kurnool', 'AP', 3),
  c('rajahmundry', 'Rajahmundry', 'AP', 3, { aka: 'Rajamahendravaram' }),
  c('kakinada', 'Kakinada', 'AP', 3),
  // Arunachal Pradesh
  c('itanagar', 'Itanagar', 'AR', 3),
  // Assam
  c('guwahati', 'Guwahati', 'AS', 2),
  c('silchar', 'Silchar', 'AS', 3),
  c('dibrugarh', 'Dibrugarh', 'AS', 3),
  c('jorhat', 'Jorhat', 'AS', 3),
  // Bihar
  c('patna', 'Patna', 'BR', 2),
  c('gaya', 'Gaya', 'BR', 3),
  c('bhagalpur', 'Bhagalpur', 'BR', 3),
  c('muzaffarpur', 'Muzaffarpur', 'BR', 3),
  c('darbhanga', 'Darbhanga', 'BR', 3),
  // Chhattisgarh
  c('raipur', 'Raipur', 'CG', 2),
  c('bhilai', 'Bhilai', 'CG', 3),
  c('bilaspur', 'Bilaspur', 'CG', 3),
  // Chandigarh
  c('chandigarh', 'Chandigarh', 'CH', 2),
  // Goa
  c('panaji', 'Panaji', 'GA', 3, { aka: 'Panjim' }),
  c('margao', 'Margao', 'GA', 3),
  // Gujarat
  c('surat', 'Surat', 'GJ', 2),
  c('vadodara', 'Vadodara', 'GJ', 2),
  c('rajkot', 'Rajkot', 'GJ', 2),
  c('gandhinagar', 'Gandhinagar', 'GJ', 3),
  c('bhavnagar', 'Bhavnagar', 'GJ', 3),
  c('jamnagar', 'Jamnagar', 'GJ', 3),
  c('anand', 'Anand', 'GJ', 3),
  // Haryana
  c('gurugram', 'Gurugram', 'HR', 2, { aka: 'Gurgaon' }),
  c('faridabad', 'Faridabad', 'HR', 2),
  c('panipat', 'Panipat', 'HR', 3),
  c('ambala', 'Ambala', 'HR', 3),
  c('karnal', 'Karnal', 'HR', 3),
  c('hisar', 'Hisar', 'HR', 3),
  c('rohtak', 'Rohtak', 'HR', 3),
  c('sonipat', 'Sonipat', 'HR', 3),
  // Himachal Pradesh
  c('shimla', 'Shimla', 'HP', 3),
  // Jammu and Kashmir
  c('srinagar', 'Srinagar', 'JK', 2),
  c('jammu', 'Jammu', 'JK', 3),
  // Jharkhand
  c('ranchi', 'Ranchi', 'JH', 2),
  c('jamshedpur', 'Jamshedpur', 'JH', 2),
  c('dhanbad', 'Dhanbad', 'JH', 3),
  c('bokaro', 'Bokaro', 'JH', 3),
  // Karnataka
  c('mysuru', 'Mysuru', 'KA', 2, { aka: 'Mysore' }),
  c('mangaluru', 'Mangaluru', 'KA', 2, { aka: 'Mangalore' }),
  c('hubballi', 'Hubballi', 'KA', 3, { aka: 'Hubli' }),
  c('belagavi', 'Belagavi', 'KA', 3, { aka: 'Belgaum' }),
  c('davanagere', 'Davanagere', 'KA', 3),
  c('kalaburagi', 'Kalaburagi', 'KA', 3, { aka: 'Gulbarga' }),
  c('udupi', 'Udupi', 'KA', 3),
  // Kerala
  c('kochi', 'Kochi', 'KL', 2, { aka: 'Cochin' }),
  c('thiruvananthapuram', 'Thiruvananthapuram', 'KL', 2, { aka: 'Trivandrum' }),
  c('kozhikode', 'Kozhikode', 'KL', 2, { aka: 'Calicut' }),
  c('thrissur', 'Thrissur', 'KL', 3),
  c('kollam', 'Kollam', 'KL', 3),
  c('kannur', 'Kannur', 'KL', 3),
  // Madhya Pradesh
  c('indore', 'Indore', 'MP', 2),
  c('bhopal', 'Bhopal', 'MP', 2),
  c('jabalpur', 'Jabalpur', 'MP', 2),
  c('gwalior', 'Gwalior', 'MP', 2),
  c('ujjain', 'Ujjain', 'MP', 3),
  c('sagar', 'Sagar', 'MP', 3),
  // Maharashtra
  c('nagpur', 'Nagpur', 'MH', 2),
  c('thane', 'Thane', 'MH', 2),
  c('navi-mumbai', 'Navi Mumbai', 'MH', 2),
  c('nashik', 'Nashik', 'MH', 2),
  c('chhatrapati-sambhajinagar', 'Chhatrapati Sambhajinagar', 'MH', 2, { aka: 'Aurangabad' }),
  c('kolhapur', 'Kolhapur', 'MH', 3),
  c('solapur', 'Solapur', 'MH', 3),
  c('amravati', 'Amravati', 'MH', 3),
  c('sangli', 'Sangli', 'MH', 3),
  // Manipur, Meghalaya, Mizoram, Nagaland, Sikkim, Tripura
  c('imphal', 'Imphal', 'MN', 3),
  c('shillong', 'Shillong', 'ML', 3),
  c('aizawl', 'Aizawl', 'MZ', 3),
  c('dimapur', 'Dimapur', 'NL', 3),
  c('kohima', 'Kohima', 'NL', 3),
  c('gangtok', 'Gangtok', 'SK', 3),
  c('agartala', 'Agartala', 'TR', 3),
  // Odisha
  c('bhubaneswar', 'Bhubaneswar', 'OD', 2),
  c('cuttack', 'Cuttack', 'OD', 2),
  c('rourkela', 'Rourkela', 'OD', 3),
  c('berhampur', 'Berhampur', 'OD', 3, { aka: 'Brahmapur' }),
  c('sambalpur', 'Sambalpur', 'OD', 3),
  c('balasore', 'Balasore', 'OD', 3, { aka: 'Baleswar' }),
  c('puri', 'Puri', 'OD', 3),
  // Puducherry
  c('puducherry', 'Puducherry', 'PY', 3, { aka: 'Pondicherry' }),
  // Punjab
  c('ludhiana', 'Ludhiana', 'PB', 2),
  c('amritsar', 'Amritsar', 'PB', 2),
  c('jalandhar', 'Jalandhar', 'PB', 2),
  c('patiala', 'Patiala', 'PB', 3),
  c('bathinda', 'Bathinda', 'PB', 3),
  c('mohali', 'Mohali', 'PB', 3),
  // Rajasthan
  c('jaipur', 'Jaipur', 'RJ', 2),
  c('jodhpur', 'Jodhpur', 'RJ', 2),
  c('udaipur', 'Udaipur', 'RJ', 2),
  c('kota', 'Kota', 'RJ', 2),
  c('ajmer', 'Ajmer', 'RJ', 3),
  c('bikaner', 'Bikaner', 'RJ', 3),
  c('alwar', 'Alwar', 'RJ', 3),
  c('bhilwara', 'Bhilwara', 'RJ', 3),
  // Tamil Nadu
  c('coimbatore', 'Coimbatore', 'TN', 2),
  c('madurai', 'Madurai', 'TN', 2),
  c('tiruchirappalli', 'Tiruchirappalli', 'TN', 2, { aka: 'Trichy' }),
  c('salem', 'Salem', 'TN', 3),
  c('tiruppur', 'Tiruppur', 'TN', 3),
  c('vellore', 'Vellore', 'TN', 3),
  c('tirunelveli', 'Tirunelveli', 'TN', 3),
  c('erode', 'Erode', 'TN', 3),
  // Telangana
  c('warangal', 'Warangal', 'TG', 2),
  c('karimnagar', 'Karimnagar', 'TG', 3),
  c('nizamabad', 'Nizamabad', 'TG', 3),
  c('khammam', 'Khammam', 'TG', 3),
  // Uttar Pradesh
  c('lucknow', 'Lucknow', 'UP', 2),
  c('kanpur', 'Kanpur', 'UP', 2),
  c('noida', 'Noida', 'UP', 2),
  c('ghaziabad', 'Ghaziabad', 'UP', 2),
  c('agra', 'Agra', 'UP', 2),
  c('varanasi', 'Varanasi', 'UP', 2),
  c('prayagraj', 'Prayagraj', 'UP', 2, { aka: 'Allahabad' }),
  c('meerut', 'Meerut', 'UP', 2),
  c('greater-noida', 'Greater Noida', 'UP', 3),
  c('bareilly', 'Bareilly', 'UP', 3),
  c('aligarh', 'Aligarh', 'UP', 3),
  c('moradabad', 'Moradabad', 'UP', 3),
  c('gorakhpur', 'Gorakhpur', 'UP', 3),
  c('jhansi', 'Jhansi', 'UP', 3),
  c('mathura', 'Mathura', 'UP', 3),
  // Uttarakhand
  c('dehradun', 'Dehradun', 'UK', 2),
  c('haridwar', 'Haridwar', 'UK', 3),
  c('haldwani', 'Haldwani', 'UK', 3),
  c('rishikesh', 'Rishikesh', 'UK', 3),
  // West Bengal
  c('howrah', 'Howrah', 'WB', 2),
  c('siliguri', 'Siliguri', 'WB', 2),
  c('durgapur', 'Durgapur', 'WB', 3),
  c('asansol', 'Asansol', 'WB', 3),
  c('kharagpur', 'Kharagpur', 'WB', 3),
  // More cities (13 Dec 2026)
  // Andhra Pradesh
  c('anantapur', 'Anantapur', 'AP', 3, { aka: 'Anantapuramu' }),
  c('kadapa', 'Kadapa', 'AP', 3),
  c('eluru', 'Eluru', 'AP', 3),
  c('ongole', 'Ongole', 'AP', 3),
  c('vizianagaram', 'Vizianagaram', 'AP', 3),
  c('chittoor', 'Chittoor', 'AP', 3),
  c('srikakulam', 'Srikakulam', 'AP', 3),
  c('machilipatnam', 'Machilipatnam', 'AP', 3),
  c('tenali', 'Tenali', 'AP', 3),
  c('proddatur', 'Proddatur', 'AP', 3),
  c('hindupur', 'Hindupur', 'AP', 3),
  c('bhimavaram', 'Bhimavaram', 'AP', 3),
  // Assam
  c('tezpur', 'Tezpur', 'AS', 3),
  c('nagaon', 'Nagaon', 'AS', 3),
  c('tinsukia', 'Tinsukia', 'AS', 3),
  c('bongaigaon', 'Bongaigaon', 'AS', 3),
  // Bihar
  c('purnia', 'Purnia', 'BR', 3),
  c('arrah', 'Arrah', 'BR', 3, { aka: 'Ara' }),
  c('begusarai', 'Begusarai', 'BR', 3),
  c('katihar', 'Katihar', 'BR', 3),
  c('munger', 'Munger', 'BR', 3),
  c('chhapra', 'Chhapra', 'BR', 3),
  c('hajipur', 'Hajipur', 'BR', 3),
  c('bihar-sharif', 'Bihar Sharif', 'BR', 3),
  c('sasaram', 'Sasaram', 'BR', 3),
  // Chhattisgarh
  c('korba', 'Korba', 'CG', 3),
  c('durg', 'Durg', 'CG', 3),
  c('rajnandgaon', 'Rajnandgaon', 'CG', 3),
  c('raigarh', 'Raigarh', 'CG', 3),
  c('jagdalpur', 'Jagdalpur', 'CG', 3),
  c('ambikapur', 'Ambikapur', 'CG', 3),
  // Goa
  c('vasco-da-gama', 'Vasco da Gama', 'GA', 3),
  c('mapusa', 'Mapusa', 'GA', 3),
  // Gujarat
  c('junagadh', 'Junagadh', 'GJ', 3),
  c('gandhidham', 'Gandhidham', 'GJ', 3),
  c('nadiad', 'Nadiad', 'GJ', 3),
  c('morbi', 'Morbi', 'GJ', 3),
  c('mehsana', 'Mehsana', 'GJ', 3),
  c('bharuch', 'Bharuch', 'GJ', 3),
  c('vapi', 'Vapi', 'GJ', 3),
  c('navsari', 'Navsari', 'GJ', 3),
  c('porbandar', 'Porbandar', 'GJ', 3),
  c('bhuj', 'Bhuj', 'GJ', 3),
  // Haryana
  c('yamunanagar', 'Yamunanagar', 'HR', 3),
  c('panchkula', 'Panchkula', 'HR', 3),
  c('bhiwani', 'Bhiwani', 'HR', 3),
  c('rewari', 'Rewari', 'HR', 3),
  c('kurukshetra', 'Kurukshetra', 'HR', 3),
  c('sirsa', 'Sirsa', 'HR', 3),
  // Himachal Pradesh
  c('dharamshala', 'Dharamshala', 'HP', 3),
  c('mandi', 'Mandi', 'HP', 3),
  c('solan', 'Solan', 'HP', 3),
  c('kullu', 'Kullu', 'HP', 3),
  // Jammu and Kashmir, Ladakh
  c('anantnag', 'Anantnag', 'JK', 3),
  c('baramulla', 'Baramulla', 'JK', 3),
  c('leh', 'Leh', 'LA', 3),
  // Jharkhand
  c('deoghar', 'Deoghar', 'JH', 3),
  c('hazaribagh', 'Hazaribagh', 'JH', 3),
  c('giridih', 'Giridih', 'JH', 3),
  // Karnataka
  c('shivamogga', 'Shivamogga', 'KA', 3, { aka: 'Shimoga' }),
  c('tumakuru', 'Tumakuru', 'KA', 3, { aka: 'Tumkur' }),
  c('ballari', 'Ballari', 'KA', 3, { aka: 'Bellary' }),
  c('vijayapura', 'Vijayapura', 'KA', 3, { aka: 'Bijapur' }),
  c('hassan', 'Hassan', 'KA', 3),
  c('raichur', 'Raichur', 'KA', 3),
  c('bidar', 'Bidar', 'KA', 3),
  c('chitradurga', 'Chitradurga', 'KA', 3),
  c('mandya', 'Mandya', 'KA', 3),
  // Kerala
  c('kottayam', 'Kottayam', 'KL', 3),
  c('alappuzha', 'Alappuzha', 'KL', 3, { aka: 'Alleppey' }),
  c('palakkad', 'Palakkad', 'KL', 3, { aka: 'Palghat' }),
  c('malappuram', 'Malappuram', 'KL', 3),
  c('kasaragod', 'Kasaragod', 'KL', 3),
  // Madhya Pradesh
  c('rewa', 'Rewa', 'MP', 3),
  c('satna', 'Satna', 'MP', 3),
  c('ratlam', 'Ratlam', 'MP', 3),
  c('dewas', 'Dewas', 'MP', 3),
  c('katni', 'Katni', 'MP', 3),
  c('singrauli', 'Singrauli', 'MP', 3),
  c('burhanpur', 'Burhanpur', 'MP', 3),
  c('khandwa', 'Khandwa', 'MP', 3),
  c('chhindwara', 'Chhindwara', 'MP', 3),
  c('morena', 'Morena', 'MP', 3),
  // Maharashtra
  c('pimpri-chinchwad', 'Pimpri-Chinchwad', 'MH', 2),
  c('kalyan-dombivli', 'Kalyan-Dombivli', 'MH', 2),
  c('vasai-virar', 'Vasai-Virar', 'MH', 2),
  c('bhiwandi', 'Bhiwandi', 'MH', 3),
  c('panvel', 'Panvel', 'MH', 3),
  c('akola', 'Akola', 'MH', 3),
  c('jalgaon', 'Jalgaon', 'MH', 3),
  c('latur', 'Latur', 'MH', 3),
  c('dhule', 'Dhule', 'MH', 3),
  c('ahilyanagar', 'Ahilyanagar', 'MH', 3, { aka: 'Ahmednagar' }),
  c('chandrapur', 'Chandrapur', 'MH', 3),
  c('parbhani', 'Parbhani', 'MH', 3),
  c('nanded', 'Nanded', 'MH', 3),
  c('satara', 'Satara', 'MH', 3),
  c('ratnagiri', 'Ratnagiri', 'MH', 3),
  c('ichalkaranji', 'Ichalkaranji', 'MH', 3),
  c('jalna', 'Jalna', 'MH', 3),
  c('wardha', 'Wardha', 'MH', 3),
  c('yavatmal', 'Yavatmal', 'MH', 3),
  c('beed', 'Beed', 'MH', 3),
  // Meghalaya
  c('tura', 'Tura', 'ML', 3),
  // Odisha
  c('bhadrak', 'Bhadrak', 'OD', 3),
  c('baripada', 'Baripada', 'OD', 3),
  c('jharsuguda', 'Jharsuguda', 'OD', 3),
  c('angul', 'Angul', 'OD', 3),
  c('paradip', 'Paradip', 'OD', 3),
  c('bargarh', 'Bargarh', 'OD', 3),
  c('jajpur', 'Jajpur', 'OD', 3),
  c('dhenkanal', 'Dhenkanal', 'OD', 3),
  c('kendujhar', 'Kendujhar', 'OD', 3, { aka: 'Keonjhar' }),
  c('rayagada', 'Rayagada', 'OD', 3),
  c('balangir', 'Balangir', 'OD', 3, { aka: 'Bolangir' }),
  c('bhawanipatna', 'Bhawanipatna', 'OD', 3),
  c('koraput', 'Koraput', 'OD', 3),
  c('kendrapara', 'Kendrapara', 'OD', 3),
  // Punjab
  c('hoshiarpur', 'Hoshiarpur', 'PB', 3),
  c('pathankot', 'Pathankot', 'PB', 3),
  c('moga', 'Moga', 'PB', 3),
  c('phagwara', 'Phagwara', 'PB', 3),
  c('firozpur', 'Firozpur', 'PB', 3),
  c('kapurthala', 'Kapurthala', 'PB', 3),
  // Rajasthan
  c('sikar', 'Sikar', 'RJ', 3),
  c('sri-ganganagar', 'Sri Ganganagar', 'RJ', 3),
  c('pali', 'Pali', 'RJ', 3),
  c('bharatpur', 'Bharatpur', 'RJ', 3),
  c('chittorgarh', 'Chittorgarh', 'RJ', 3),
  c('jhunjhunu', 'Jhunjhunu', 'RJ', 3),
  c('barmer', 'Barmer', 'RJ', 3),
  // Tamil Nadu
  c('thoothukudi', 'Thoothukudi', 'TN', 3, { aka: 'Tuticorin' }),
  c('thanjavur', 'Thanjavur', 'TN', 3),
  c('dindigul', 'Dindigul', 'TN', 3),
  c('kanchipuram', 'Kanchipuram', 'TN', 3),
  c('nagercoil', 'Nagercoil', 'TN', 3),
  c('karur', 'Karur', 'TN', 3),
  c('hosur', 'Hosur', 'TN', 3),
  c('kumbakonam', 'Kumbakonam', 'TN', 3),
  c('cuddalore', 'Cuddalore', 'TN', 3),
  c('sivakasi', 'Sivakasi', 'TN', 3),
  // Telangana
  c('mahbubnagar', 'Mahbubnagar', 'TG', 3),
  c('nalgonda', 'Nalgonda', 'TG', 3),
  c('ramagundam', 'Ramagundam', 'TG', 3),
  c('adilabad', 'Adilabad', 'TG', 3),
  c('suryapet', 'Suryapet', 'TG', 3),
  c('siddipet', 'Siddipet', 'TG', 3),
  // Uttar Pradesh
  c('saharanpur', 'Saharanpur', 'UP', 3),
  c('firozabad', 'Firozabad', 'UP', 3),
  c('muzaffarnagar', 'Muzaffarnagar', 'UP', 3),
  c('shahjahanpur', 'Shahjahanpur', 'UP', 3),
  c('rampur', 'Rampur', 'UP', 3),
  c('ayodhya', 'Ayodhya', 'UP', 3),
  c('mirzapur', 'Mirzapur', 'UP', 3),
  c('etawah', 'Etawah', 'UP', 3),
  c('bulandshahr', 'Bulandshahr', 'UP', 3),
  c('hapur', 'Hapur', 'UP', 3),
  c('rae-bareli', 'Rae Bareli', 'UP', 3),
  c('azamgarh', 'Azamgarh', 'UP', 3),
  c('sitapur', 'Sitapur', 'UP', 3),
  // Uttarakhand
  c('roorkee', 'Roorkee', 'UK', 3),
  c('rudrapur', 'Rudrapur', 'UK', 3),
  c('kashipur', 'Kashipur', 'UK', 3),
  // West Bengal
  c('bardhaman', 'Bardhaman', 'WB', 3, { aka: 'Burdwan' }),
  c('malda', 'Malda', 'WB', 3),
  c('baharampur', 'Baharampur', 'WB', 3, { aka: 'Berhampore' }),
  c('krishnanagar', 'Krishnanagar', 'WB', 3),
  c('haldia', 'Haldia', 'WB', 3),
  c('jalpaiguri', 'Jalpaiguri', 'WB', 3),
  c('cooch-behar', 'Cooch Behar', 'WB', 3),
];

const BY_SLUG = new Map(CITIES.map((x) => [x.slug, x]));
export const cityBySlug = (slug: string): City | undefined => BY_SLUG.get(slug);

/**
 * Other cities in the same state: its big cities first, then the ones that
 * follow this city alphabetically, so every small city is linked from a few
 * neighbours and not only from the list on /salon-app.
 */
export function nearby(city: City, n = 6): City[] {
  const same = CITIES.filter((x) => x.state === city.state && x !== city);
  const big = same.filter((x) => x.tier < 3).sort((a, b) => a.tier - b.tier || a.name.localeCompare(b.name)).slice(0, 3);
  const all = CITIES.filter((x) => x.state === city.state).sort((a, b) => a.name.localeCompare(b.name));
  const at = all.indexOf(city);
  const after = [...all.slice(at + 1), ...all.slice(0, at)].filter((x) => !big.includes(x));
  return [...big, ...after].slice(0, n);
}

/** States with at least one city page, alphabetically, each with its cities. */
export function byState(): { state: StateInfo; cities: City[] }[] {
  const m = new Map<StateInfo, City[]>();
  for (const x of CITIES) m.set(x.state, [...(m.get(x.state) ?? []), x]);
  return [...m.entries()]
    .map(([state, cities]) => ({ state, cities: cities.sort((a, b) => a.name.localeCompare(b.name)) }))
    .sort((a, b) => a.state.name.localeCompare(b.state.name));
}
