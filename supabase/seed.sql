-- Vocabulario de muestra para desarrollo y pruebas (Plan 3a). El Plan 2 lo sustituirá por el real.
-- Se carga con `npx supabase db reset`. 132 palabras A1–A2 en 6 temas.
-- Reglas: verbos sin «to»; en inglés, sustantivos sin artículo; IPA americana entre barras.

create temp table seed_topics (slug text, sort_order int, name_es text, name_en text);
insert into seed_topics values
  ('family', 1, 'Familia', 'Family'),
  ('food', 2, 'Comida', 'Food'),
  ('clothes', 3, 'Ropa', 'Clothes'),
  ('home', 4, 'Casa', 'Home'),
  ('school', 5, 'Escuela', 'School'),
  ('travel', 6, 'Viajes', 'Travel');

-- topic, cefr, pos, es, pista, en, ipa, alternativas en inglés, ejemplo es, ejemplo en
create temp table seed_words (
  n serial, topic text, cefr text, pos text, es text, hint text, en text, ipa text,
  alts text[], ex_es text, ex_en text
);
insert into seed_words (topic, cefr, pos, es, hint, en, ipa, alts, ex_es, ex_en) values
-- Familia · A1 (25)
('family','A1','noun','la madre',null,'mother','/ˈmʌðər/','{mom,mum}','Mi madre es profesora.','My mother is a teacher.'),
('family','A1','noun','el padre',null,'father','/ˈfɑːðər/','{dad}','Mi padre cocina muy bien.','My father cooks very well.'),
('family','A1','noun','el hermano',null,'brother','/ˈbrʌðər/','{}','Tengo un hermano mayor.','I have an older brother.'),
('family','A1','noun','la hermana',null,'sister','/ˈsɪstər/','{}','Mi hermana se llama Lucía.','My sister is called Lucía.'),
('family','A1','noun','el hijo',null,'son','/sʌn/','{}','Su hijo tiene tres años.','Her son is three years old.'),
('family','A1','noun','la hija',null,'daughter','/ˈdɔːtər/','{}',null,null),
('family','A1','noun','el abuelo',null,'grandfather','/ˈɡrænˌfɑːðər/','{grandpa}',null,null),
('family','A1','noun','la abuela',null,'grandmother','/ˈɡrænˌmʌðər/','{grandma,granny}','Mi abuela vive en el pueblo.','My grandmother lives in the village.'),
('family','A1','noun','el tío',null,'uncle','/ˈʌŋkəl/','{}',null,null),
('family','A1','noun','la tía',null,'aunt','/ænt/','{}',null,null),
('family','A1','noun','el primo',null,'cousin','/ˈkʌzən/','{}',null,null),
('family','A1','noun','el bebé',null,'baby','/ˈbeɪbi/','{}','El bebé está durmiendo.','The baby is sleeping.'),
('family','A1','noun','la familia',null,'family','/ˈfæməli/','{}','Tengo una familia grande.','I have a big family.'),
('family','A1','noun','el marido',null,'husband','/ˈhʌzbənd/','{}',null,null),
('family','A1','noun','la mujer','esposa','wife','/waɪf/','{}',null,null),
('family','A1','noun','el niño','en general','child','/tʃaɪld/','{kid}',null,null),
('family','A1','noun','los padres','madre y padre','parents','/ˈpɛrənts/','{}','Mis padres viven en Sevilla.','My parents live in Seville.'),
('family','A1','noun','el amigo',null,'friend','/frɛnd/','{}','Ana es mi mejor amiga.','Ana is my best friend.'),
('family','A1','noun','el nombre',null,'name','/neɪm/','{}','¿Cuál es tu nombre?','What is your name?'),
('family','A1','adjective','casado',null,'married','/ˈmærid/','{}',null,null),
('family','A1','adjective','joven',null,'young','/jʌŋ/','{}',null,null),
('family','A1','adjective','viejo',null,'old','/oʊld/','{}',null,null),
('family','A1','verb','querer','amar','love','/lʌv/','{}','Te quiero mucho.','I love you very much.'),
('family','A1','verb','vivir',null,'live','/lɪv/','{}',null,null),
('family','A1','noun','el hombre',null,'man','/mæn/','{}',null,null),
-- Comida · A1 (30)
('food','A1','noun','la manzana',null,'apple','/ˈæpəl/','{}','Una manzana al día.','An apple a day.'),
('food','A1','noun','el pan',null,'bread','/brɛd/','{}','Compro pan cada mañana.','I buy bread every morning.'),
('food','A1','noun','el agua',null,'water','/ˈwɔːtər/','{}','¿Me das un vaso de agua?','Can I have a glass of water?'),
('food','A1','noun','la leche',null,'milk','/mɪlk/','{}','No queda leche.','There is no milk left.'),
('food','A1','noun','el huevo',null,'egg','/ɛɡ/','{}',null,null),
('food','A1','noun','el queso',null,'cheese','/tʃiːz/','{}','Me encanta el queso.','I love cheese.'),
('food','A1','noun','la carne',null,'meat','/miːt/','{}',null,null),
('food','A1','noun','el pescado','para comer','fish','/fɪʃ/','{}','Comemos pescado los viernes.','We eat fish on Fridays.'),
('food','A1','noun','el pollo','para comer','chicken','/ˈtʃɪkən/','{}',null,null),
('food','A1','noun','el arroz',null,'rice','/raɪs/','{}',null,null),
('food','A1','noun','la fruta',null,'fruit','/fruːt/','{}',null,null),
('food','A1','noun','el plátano',null,'banana','/bəˈnænə/','{}',null,null),
('food','A1','noun','la naranja','fruta','orange','/ˈɔːrɪndʒ/','{}',null,null),
('food','A1','noun','el café',null,'coffee','/ˈkɔːfi/','{}','Tomo café con leche.','I drink coffee with milk.'),
('food','A1','noun','el té',null,'tea','/tiː/','{}',null,null),
('food','A1','noun','el zumo',null,'juice','/dʒuːs/','{}',null,null),
('food','A1','noun','el azúcar',null,'sugar','/ˈʃʊɡər/','{}',null,null),
('food','A1','noun','la sal',null,'salt','/sɔːlt/','{}',null,null),
('food','A1','noun','el desayuno',null,'breakfast','/ˈbrɛkfəst/','{}','El desayuno está listo.','Breakfast is ready.'),
('food','A1','noun','la comida','del mediodía','lunch','/lʌntʃ/','{}',null,null),
('food','A1','noun','la cena',null,'dinner','/ˈdɪnər/','{supper}','La cena es a las nueve.','Dinner is at nine.'),
('food','A1','verb','comer',null,'eat','/iːt/','{}',null,null),
('food','A1','verb','beber',null,'drink','/drɪŋk/','{}',null,null),
('food','A1','noun','la patata',null,'potato','/pəˈteɪtoʊ/','{}',null,null),
('food','A1','noun','el tomate',null,'tomato','/təˈmeɪtoʊ/','{}',null,null),
('food','A1','noun','la sopa',null,'soup','/suːp/','{}',null,null),
('food','A1','noun','la tarta',null,'cake','/keɪk/','{}','Hice una tarta de chocolate.','I made a chocolate cake.'),
('food','A1','noun','el helado',null,'ice cream','/ˈaɪs ˌkriːm/','{ice-cream}',null,null),
('food','A1','noun','la galleta',null,'cookie','/ˈkʊki/','{biscuit}',null,null),
('food','A1','noun','la ensalada',null,'salad','/ˈsæləd/','{}',null,null),
-- Casa · A1 (12)
('home','A1','noun','la casa',null,'house','/haʊs/','{home}','Mi casa tiene jardín.','My house has a garden.'),
('home','A1','noun','la puerta',null,'door','/dɔːr/','{}','Cierra la puerta, por favor.','Close the door, please.'),
('home','A1','noun','la ventana',null,'window','/ˈwɪndoʊ/','{}',null,null),
('home','A1','noun','la mesa',null,'table','/ˈteɪbəl/','{}',null,null),
('home','A1','noun','la silla',null,'chair','/tʃɛr/','{}',null,null),
('home','A1','noun','la cama',null,'bed','/bɛd/','{}','Me voy a la cama.','I am going to bed.'),
('home','A1','noun','la cocina','habitación','kitchen','/ˈkɪtʃən/','{}','Estamos en la cocina.','We are in the kitchen.'),
('home','A1','noun','el baño',null,'bathroom','/ˈbæθˌruːm/','{}',null,null),
('home','A1','noun','el dormitorio',null,'bedroom','/ˈbɛdˌruːm/','{}',null,null),
('home','A1','noun','la habitación',null,'room','/ruːm/','{}',null,null),
('home','A1','noun','el jardín',null,'garden','/ˈɡɑːrdən/','{yard}',null,null),
('home','A1','verb','dormir',null,'sleep','/sliːp/','{}','Duermo ocho horas.','I sleep eight hours.'),
-- Comida · A2 (22)
('food','A2','noun','el ajo',null,'garlic','/ˈɡɑːrlɪk/','{}',null,null),
('food','A2','noun','la cebolla',null,'onion','/ˈʌnjən/','{}','Corta la cebolla en trozos.','Cut the onion into pieces.'),
('food','A2','noun','la zanahoria',null,'carrot','/ˈkærət/','{}',null,null),
('food','A2','noun','la fresa',null,'strawberry','/ˈstrɔːˌbɛri/','{}',null,null),
('food','A2','noun','la uva',null,'grape','/ɡreɪp/','{}',null,null),
('food','A2','noun','el limón',null,'lemon','/ˈlɛmən/','{}',null,null),
('food','A2','noun','la mantequilla',null,'butter','/ˈbʌtər/','{}',null,null),
('food','A2','noun','el aceite',null,'oil','/ɔɪl/','{}','Usa aceite de oliva.','Use olive oil.'),
('food','A2','noun','la harina',null,'flour','/ˈflaʊər/','{}',null,null),
('food','A2','noun','el cerdo','carne','pork','/pɔːrk/','{}',null,null),
('food','A2','noun','la ternera','carne','beef','/biːf/','{}',null,null),
('food','A2','noun','el marisco',null,'seafood','/ˈsiːˌfuːd/','{}',null,null),
('food','A2','noun','la cuchara',null,'spoon','/spuːn/','{}',null,null),
('food','A2','noun','el tenedor',null,'fork','/fɔːrk/','{}',null,null),
('food','A2','noun','el cuchillo',null,'knife','/naɪf/','{}',null,null),
('food','A2','noun','el plato','de la vajilla','plate','/pleɪt/','{dish}',null,null),
('food','A2','noun','el vaso','para beber','glass','/ɡlæs/','{}',null,null),
('food','A2','noun','el camarero',null,'waiter','/ˈweɪtər/','{}','El camarero trae la carta.','The waiter brings the menu.'),
('food','A2','noun','la cuenta','en el restaurante','bill','/bɪl/','{check}','La cuenta, por favor.','The bill, please.'),
('food','A2','verb','hervir',null,'boil','/bɔɪl/','{}',null,null),
('food','A2','verb','freír',null,'fry','/fraɪ/','{}',null,null),
('food','A2','adjective','picante',null,'spicy','/ˈspaɪsi/','{hot}','Esta salsa es muy picante.','This sauce is very spicy.'),
-- Ropa · A2 (10)
('clothes','A2','noun','la camisa',null,'shirt','/ʃɜːrt/','{}','Llevo una camisa blanca.','I am wearing a white shirt.'),
('clothes','A2','noun','los pantalones',null,'trousers','/ˈtraʊzərz/','{pants}',null,null),
('clothes','A2','noun','el zapato',null,'shoe','/ʃuː/','{}','Estos zapatos son nuevos.','These shoes are new.'),
('clothes','A2','noun','el vestido',null,'dress','/drɛs/','{}','Su vestido es azul.','Her dress is blue.'),
('clothes','A2','noun','la falda',null,'skirt','/skɜːrt/','{}',null,null),
('clothes','A2','noun','el abrigo',null,'coat','/koʊt/','{}','Hace frío, ponte el abrigo.','It is cold, put on your coat.'),
('clothes','A2','noun','la chaqueta',null,'jacket','/ˈdʒækɪt/','{}',null,null),
('clothes','A2','noun','el sombrero',null,'hat','/hæt/','{}',null,null),
('clothes','A2','noun','el calcetín',null,'sock','/sɑːk/','{}',null,null),
('clothes','A2','verb','llevar','ropa puesta','wear','/wɛr/','{}',null,null),
-- Escuela · A2 (21)
('school','A2','noun','la escuela',null,'school','/skuːl/','{}','Voy a la escuela andando.','I walk to school.'),
('school','A2','noun','el profesor',null,'teacher','/ˈtiːtʃər/','{}',null,null),
('school','A2','noun','el estudiante',null,'student','/ˈstuːdənt/','{pupil}',null,null),
('school','A2','noun','el libro',null,'book','/bʊk/','{}','Estoy leyendo un libro.','I am reading a book.'),
('school','A2','noun','el lápiz',null,'pencil','/ˈpɛnsəl/','{}',null,null),
('school','A2','noun','el bolígrafo',null,'pen','/pɛn/','{}',null,null),
('school','A2','noun','el cuaderno',null,'notebook','/ˈnoʊtˌbʊk/','{}',null,null),
('school','A2','noun','el examen',null,'exam','/ɪɡˈzæm/','{test}','Mañana tengo un examen.','I have an exam tomorrow.'),
('school','A2','noun','los deberes',null,'homework','/ˈhoʊmˌwɜːrk/','{}','Haz los deberes.','Do your homework.'),
('school','A2','noun','la clase','lección','lesson','/ˈlɛsən/','{class}',null,null),
('school','A2','noun','la pizarra',null,'board','/bɔːrd/','{blackboard,whiteboard}',null,null),
('school','A2','noun','la mochila',null,'backpack','/ˈbækˌpæk/','{rucksack,schoolbag}',null,null),
('school','A2','noun','la asignatura',null,'subject','/ˈsʌbdʒɪkt/','{}',null,null),
('school','A2','verb','aprender',null,'learn','/lɜːrn/','{}','Quiero aprender inglés.','I want to learn English.'),
('school','A2','verb','enseñar',null,'teach','/tiːtʃ/','{}',null,null),
('school','A2','verb','leer',null,'read','/riːd/','{}',null,null),
('school','A2','verb','escribir',null,'write','/raɪt/','{}',null,null),
('school','A2','verb','estudiar',null,'study','/ˈstʌdi/','{}','Estudio por la tarde.','I study in the afternoon.'),
('school','A2','noun','la pregunta',null,'question','/ˈkwɛstʃən/','{}',null,null),
('school','A2','noun','la respuesta',null,'answer','/ˈænsər/','{}',null,null),
('school','A2','verb','aprobar','un examen','pass','/pæs/','{}','He aprobado el examen.','I passed the exam.'),
-- Viajes · A2 (12)
('travel','A2','noun','el billete',null,'ticket','/ˈtɪkɪt/','{}','Compré dos billetes de tren.','I bought two train tickets.'),
('travel','A2','noun','el equipaje',null,'luggage','/ˈlʌɡɪdʒ/','{baggage}',null,null),
('travel','A2','noun','la maleta',null,'suitcase','/ˈsuːtˌkeɪs/','{}',null,null),
('travel','A2','noun','el aeropuerto',null,'airport','/ˈɛrˌpɔːrt/','{}','El aeropuerto está lejos.','The airport is far away.'),
('travel','A2','noun','el vuelo',null,'flight','/flaɪt/','{}','El vuelo sale a las diez.','The flight leaves at ten.'),
('travel','A2','noun','el pasaporte',null,'passport','/ˈpæsˌpɔːrt/','{}',null,null),
('travel','A2','noun','el hotel',null,'hotel','/hoʊˈtɛl/','{}',null,null),
('travel','A2','noun','la playa',null,'beach','/biːtʃ/','{}','Vamos a la playa en verano.','We go to the beach in summer.'),
('travel','A2','noun','el mapa',null,'map','/mæp/','{}',null,null),
('travel','A2','verb','viajar',null,'travel','/ˈtrævəl/','{}','Me gusta viajar.','I like to travel.'),
('travel','A2','verb','reservar','una habitación','book','/bʊk/','{reserve}',null,null),
('travel','A2','noun','la estación','de tren o autobús','station','/ˈsteɪʃən/','{}',null,null);

do $$
declare
  w record;
  v_concept bigint;
  v_group uuid;
begin
  insert into public.topics (slug, sort_order, icon)
  select slug, sort_order, slug from seed_topics;
  insert into public.topic_names (topic_id, lang, name)
  select t.id, x.lang, x.name
  from seed_topics s
  join public.topics t on t.slug = s.slug
  cross join lateral (values ('es', s.name_es), ('en', s.name_en)) x (lang, name);

  for w in select * from seed_words order by n loop
    insert into public.concepts (pos) values (w.pos) returning id into v_concept;
    insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank)
    values (v_concept, 'en', w.cefr, w.n * 10);
    insert into public.concept_topics (concept_id, topic_id)
    select v_concept, t.id from public.topics t where t.slug = w.topic;
    insert into public.lexemes (concept_id, lang, text, is_primary, hint)
    values (v_concept, 'es', w.es, true, w.hint);
    insert into public.lexemes (concept_id, lang, text, is_primary, ipa)
    values (v_concept, 'en', w.en, true, w.ipa);
    insert into public.lexemes (concept_id, lang, text, is_primary)
    select v_concept, 'en', a, false from unnest(w.alts) a;
    if w.ex_es is not null then
      v_group := gen_random_uuid();
      insert into public.examples (concept_id, lang, text, group_id)
      values (v_concept, 'es', w.ex_es, v_group), (v_concept, 'en', w.ex_en, v_group);
    end if;
  end loop;
end;
$$;

select public.generate_lessons('en');

drop table seed_words;
drop table seed_topics;
