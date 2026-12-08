-- ÁLIBI · banco seguro para salas online
-- Execute este arquivo inteiro no SQL Editor do seu projeto Supabase.

create extension if not exists pgcrypto;

create table if not exists public.alibi_rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  phase text not null default 'waiting' check (phase in ('waiting','reveal','discussion','voting','results')),
  current_round integer not null default 0,
  category text,
  created_at timestamptz not null default now()
);

create table if not exists public.alibi_players (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.alibi_rooms(id) on delete cascade,
  name text not null check (char_length(name) between 2 and 18),
  token uuid not null unique,
  is_host boolean not null default false,
  ready_round integer not null default 0,
  joined_at timestamptz not null default now()
);

create index if not exists alibi_players_room_idx on public.alibi_players(room_id);

create table if not exists public.alibi_words (
  id bigserial primary key,
  category text not null,
  word text not null,
  hint text,
  unique(category, word)
);

create table if not exists public.alibi_round_assignments (
  room_id uuid not null references public.alibi_rooms(id) on delete cascade,
  round_no integer not null,
  player_id uuid not null references public.alibi_players(id) on delete cascade,
  word text not null,
  hint text,
  is_impostor boolean not null default false,
  primary key (room_id, round_no, player_id)
);

alter table public.alibi_words add column if not exists hint text;
alter table public.alibi_round_assignments add column if not exists hint text;

create table if not exists public.alibi_votes (
  room_id uuid not null references public.alibi_rooms(id) on delete cascade,
  round_no integer not null,
  voter_id uuid not null references public.alibi_players(id) on delete cascade,
  target_id uuid not null references public.alibi_players(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (room_id, round_no, voter_id),
  check (voter_id <> target_id)
);

-- Os clientes não consultam tabelas diretamente. Toda leitura passa por RPCs
-- SECURITY DEFINER que validam o token secreto de cada participante.
alter table public.alibi_rooms enable row level security;
alter table public.alibi_players enable row level security;
alter table public.alibi_words enable row level security;
alter table public.alibi_round_assignments enable row level security;
alter table public.alibi_votes enable row level security;

revoke all on public.alibi_rooms, public.alibi_players, public.alibi_words,
  public.alibi_round_assignments, public.alibi_votes from anon, authenticated;

insert into public.alibi_words(category, word) values
('Animais','Girafa'),('Animais','Pinguim'),('Animais','Golfinho'),('Animais','Coruja'),('Animais','Canguru'),('Animais','Tubarão'),('Animais','Polvo'),('Animais','Raposa'),('Animais','Tartaruga'),('Animais','Abelha'),
('Comidas','Lasanha'),('Comidas','Brigadeiro'),('Comidas','Acarajé'),('Comidas','Pipoca'),('Comidas','Sushi'),('Comidas','Coxinha'),('Comidas','Tapioca'),('Comidas','Hambúrguer'),('Comidas','Feijoada'),('Comidas','Sorvete'),
('Objetos','Guarda-chuva'),('Objetos','Abajur'),('Objetos','Relógio'),('Objetos','Tesoura'),('Objetos','Mochila'),('Objetos','Espelho'),('Objetos','Lanterna'),('Objetos','Câmera'),('Objetos','Garrafa'),('Objetos','Fone'),
('Lugares','Biblioteca'),('Lugares','Aeroporto'),('Lugares','Praia'),('Lugares','Hospital'),('Lugares','Museu'),('Lugares','Cinema'),('Lugares','Floresta'),('Lugares','Estádio'),('Lugares','Castelo'),('Lugares','Escola'),
('Profissões','Astronauta'),('Profissões','Detetive'),('Profissões','Chef'),('Profissões','Bombeiro'),('Profissões','Arquiteto'),('Profissões','Mágico'),('Profissões','Fotógrafo'),('Profissões','Piloto'),('Profissões','Juiz'),('Profissões','Cientista')
on conflict (category, word) do nothing;

update public.alibi_words
set hint = case word
    when 'Girafa' then 'É uma presença difícil de ignorar em um safári.'
    when 'Pinguim' then 'Seu jeito de andar chama mais atenção que sua velocidade.'
    when 'Golfinho' then 'Costuma ser associado a apresentações e acrobacias no mar.'
    when 'Coruja' then 'Virou símbolo de sabedoria em muitas histórias.'
    when 'Canguru' then 'É um dos símbolos mais lembrados da Austrália.'
    when 'Tubarão' then 'Seu nome aparece com frequência em histórias de suspense no oceano.'
    when 'Polvo' then 'É famoso por escapar de situações que parecem impossíveis.'
    when 'Raposa' then 'Em fábulas, costuma representar astúcia.'
    when 'Tartaruga' then 'É lembrada pela calma e pela longevidade.'
    when 'Abelha' then 'Tem um papel pequeno, mas importante, na produção de muitos alimentos.'
    when 'Lasanha' then 'É um prato que costuma render travessas e disputa pela última porção.'
    when 'Brigadeiro' then 'É presença quase obrigatória em comemorações brasileiras.'
    when 'Acarajé' then 'É uma das comidas de rua mais marcantes da Bahia.'
    when 'Pipoca' then 'Seu cheiro costuma anunciar uma sessão de entretenimento.'
    when 'Sushi' then 'Nele, apresentação e frescor fazem parte da experiência.'
    when 'Coxinha' then 'Faz sucesso em festas, lanchonetes e balcões de padaria.'
    when 'Tapioca' then 'No café da manhã, pode aparecer no lugar do pão.'
    when 'Hambúrguer' then 'É um clássico de lanchonetes e redes de fast-food.'
    when 'Feijoada' then 'É associada a encontros de fim de semana e bons acompanhamentos.'
    when 'Sorvete' then 'No calor, pode virar sobremesa ou até passeio.'
    when 'Guarda-chuva' then 'Costuma ser lembrado quando a previsão do tempo muda.'
    when 'Abajur' then 'Ajuda a criar um clima confortável para ler antes de dormir.'
    when 'Relógio' then 'Muita gente olha para ele mesmo com o celular por perto.'
    when 'Tesoura' then 'Quase sempre aparece em gavetas de escola ou escritório.'
    when 'Mochila' then 'Companheira de rotina de estudantes e de pequenas viagens.'
    when 'Espelho' then 'Antes de sair de casa, muita gente faz uma última conferência nele.'
    when 'Lanterna' then 'É o tipo de objeto que faz falta quando a energia acaba.'
    when 'Câmera' then 'Durante muito tempo, foi companheira inseparável de viagens.'
    when 'Garrafa' then 'É comum entre quem tenta manter o hábito de beber água.'
    when 'Fone' then 'Ajuda a criar uma bolha particular em lugares movimentados.'
    when 'Biblioteca' then 'O silêncio é quase uma regra não escrita desse lugar.'
    when 'Aeroporto' then 'Despedidas e reencontros acontecem ali todos os dias.'
    when 'Praia' then 'O movimento muda bastante conforme o clima e o feriado.'
    when 'Hospital' then 'Plantões e salas de espera fazem parte da rotina desse lugar.'
    when 'Museu' then 'Muita gente visita para ver coisas que não estão à venda.'
    when 'Cinema' then 'As luzes diminuem antes de a história começar.'
    when 'Floresta' then 'Pode esconder trilhas e sons que a cidade não tem.'
    when 'Estádio' then 'O barulho da torcida pode ser ouvido de longe.'
    when 'Castelo' then 'Aparece bastante em contos de reis, rainhas e lendas.'
    when 'Escola' then 'O sinal costuma marcar os diferentes momentos do dia.'
    when 'Astronauta' then 'É uma profissão que depende de muito treino e equipes enormes.'
    when 'Detetive' then 'Precisa juntar pequenos detalhes para entender uma história.'
    when 'Chef' then 'Seu trabalho pode continuar mesmo depois de a cozinha fechar.'
    when 'Bombeiro' then 'É chamado quando uma situação exige coragem e coordenação.'
    when 'Arquiteto' then 'Antes de existir um prédio, já existe o trabalho dessa pessoa.'
    when 'Mágico' then 'O público tenta descobrir o segredo, mas o momento certo é parte do espetáculo.'
    when 'Fotógrafo' then 'Às vezes espera bastante para conseguir registrar um único instante.'
    when 'Piloto' then 'Antes de cada viagem, existe uma rotina de checagens.'
    when 'Juiz' then 'Ouvir os dois lados é essencial para seu trabalho.'
    when 'Cientista' then 'Avança com perguntas, testes e resultados que podem surpreender.'
    else coalesce(hint, 'Pense em uma associação relacionada à palavra, sem descrevê-la diretamente.')
  end;


-- Banco ampliado: temas de cultura pop e outras variedades.
insert into public.alibi_words(category,word,hint) values
('Animais','Girafa','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Pinguim','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Golfinho','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Coruja','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Canguru','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Tubarão','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Polvo','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Raposa','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Tartaruga','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Abelha','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Leão','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Elefante','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Lobo','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Panda','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Flamingo','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Camaleão','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Morcego','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Capivara','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Ornitorrinco','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Animais','Cavalo','Pense em uma referência ligada à natureza ou ao comportamento.'),
('Comidas','Lasanha','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Brigadeiro','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Acarajé','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Pipoca','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Sushi','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Coxinha','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Tapioca','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Hambúrguer','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Feijoada','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Sorvete','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Pastel','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Churrasco','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Pudim','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Panqueca','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Pizza','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Paçoca','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Açaí','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Escondidinho','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Temaki','Pense em uma situação em que isso apareceria à mesa.'),
('Comidas','Bolo de cenoura','Pense em uma situação em que isso apareceria à mesa.'),
('Objetos','Guarda-chuva','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Abajur','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Relógio','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Tesoura','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Mochila','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Espelho','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Lanterna','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Câmera','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Garrafa','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Fone','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Teclado','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Controle remoto','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Ventilador','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Travesseiro','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Binóculo','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Microfone','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Skate','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Patins','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Carregador','Pense em um contexto cotidiano em que isso seria útil.'),
('Objetos','Óculos','Pense em um contexto cotidiano em que isso seria útil.'),
('Lugares','Biblioteca','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Aeroporto','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Praia','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Hospital','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Museu','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Cinema','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Floresta','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Estádio','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Castelo','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Escola','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Shopping','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Aquário','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Deserto','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Parque de diversões','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Restaurante','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Metrô','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Fazenda','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Ilha','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Parque aquático','Pense em uma ocasião em que alguém iria até lá.'),
('Lugares','Hotel','Pense em uma ocasião em que alguém iria até lá.'),
('Profissões','Astronauta','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Detetive','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Chef','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Bombeiro','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Arquiteto','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Mágico','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Fotógrafo','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Piloto','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Juiz','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Cientista','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Veterinário','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Dublador','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Jogador de futebol','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Youtuber','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Cantor','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Dançarino','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Jornalista','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Programador','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Ator','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Profissões','Mecânico','Pense em uma situação ou ambiente ligado a esse trabalho.'),
('Videogames','Minecraft','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Fortnite','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Roblox','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Free Fire','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','GTA V','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','The Sims','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Mario Kart','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','The Legend of Zelda','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Sonic','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Pokémon','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','God of War','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Among Us','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Valorant','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','League of Legends','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Clash Royale','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Brawl Stars','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Terraria','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Stardew Valley','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Mortal Kombat','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Street Fighter','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','EA Sports FC','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Counter-Strike','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Overwatch','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Red Dead Redemption 2','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Videogames','Hollow Knight','Pense em alguma referência do universo dos jogos, sem tentar definir o título.'),
('Famosos','Neymar','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Lionel Messi','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Cristiano Ronaldo','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Anitta','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Taylor Swift','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Beyoncé','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Rihanna','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Lady Gaga','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Ariana Grande','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Bruno Mars','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Shakira','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Bad Bunny','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Zendaya','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Tom Holland','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Dwayne Johnson','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Will Smith','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Keanu Reeves','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Pedro Pascal','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Jenna Ortega','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Ludmilla','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Iza','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Virginia Fonseca','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Ryan Gosling','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Sabrina Carpenter','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Famosos','Lewis Hamilton','É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'),
('Desenhos e Animes','Bob Esponja','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Patrick Estrela','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Scooby-Doo','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Pica-Pau','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Tom e Jerry','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Homer Simpson','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Bart Simpson','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Hora de Aventura','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Finn','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Jake','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Steven Universo','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Rick Sanchez','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Naruto','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Goku','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Luffy','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Pikachu','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Tanjiro','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Nezuko','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Sailor Moon','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Doraemon','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Cebolinha','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Mônica','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Coragem, o Cão Covarde','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Ben 10','Pense em uma referência de um universo animado que muita gente conhece.'),
('Desenhos e Animes','Shrek','Pense em uma referência de um universo animado que muita gente conhece.'),
('Filmes e Séries','Titanic','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Shrek','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Matrix','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Barbie','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Interestelar','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Avatar','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Toy Story','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Batman','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Coringa','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Frozen','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Harry Potter','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Jurassic Park','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Divertida Mente','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Homem-Aranha','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','O Rei Leão','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Stranger Things','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Wandinha','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Round 6','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','La Casa de Papel','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','The Office','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Breaking Bad','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Game of Thrones','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','The Last of Us','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Vingadores','Pense em uma história ou produção que já entrou no repertório popular.'),
('Filmes e Séries','Star Wars','Pense em uma história ou produção que já entrou no repertório popular.'),
('Música','Taylor Swift','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Beyoncé','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Rihanna','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Anitta','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Bruno Mars','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','The Weeknd','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Adele','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Billie Eilish','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Michael Jackson','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Madonna','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Queen','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Linkin Park','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Coldplay','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Marília Mendonça','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Luan Santana','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Jorge e Mateus','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Matuê','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','MC Cabelinho','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Sabrina Carpenter','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Música','Rock in Rio','Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'),
('Esportes','Futebol','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Vôlei','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Basquete','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Surfe','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Tênis','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Natação','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Boxe','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Skate','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Fórmula 1','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Ginástica artística','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Judô','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Handebol','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Rugby','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Ciclismo','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','MMA','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Badminton','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Críquete','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Atletismo','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Tênis de mesa','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Esportes','Beisebol','Pense em uma situação ligada a partidas, competições ou torcida.'),
('Internet e Memes','Nazaré confusa','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Trollface','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Grumpy Cat','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Doge','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Rickroll','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Meme do caixão','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','É sobre isso','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Calma calabreso','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Caneta azul','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Já acabou, Jéssica?','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Meme do pavê','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Giga Chad','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','NPC','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Among Us sus','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','POV','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Dancinha do TikTok','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Meme do homem-aranha','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Internet e Memes','Distracted Boyfriend','Pense em algo que circula em vídeos, piadas ou conversas online.'),
('Super-heróis','Superman','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Batman','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Mulher-Maravilha','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Homem-Aranha','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Deadpool','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Wolverine','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Pantera Negra','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Thor','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Hulk','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Homem de Ferro','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Capitão América','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Flash','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Aquaman','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Doutor Estranho','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Feiticeira Escarlate','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Lanterna Verde','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Demolidor','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Super-heróis','Tempestade','Pense em histórias de personagens extraordinários e grandes conflitos.'),
('Mitologia','Zeus','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Poseidon','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Hades','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Atena','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Medusa','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Hércules','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Minotauro','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Fênix','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Thor','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Loki','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Odin','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Anúbis','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Ícaro','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Afrodite','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Kraken','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Mitologia','Cérbero','Pense em uma referência de lendas antigas e histórias fantásticas.'),
('Jogos de tabuleiro','Banco Imobiliário','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Jogo da Vida','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Detetive','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Imagem & Ação','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Uno','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Xadrez','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Damas','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','War','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Dominó','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Batalha Naval','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Dixit','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Jenga','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Catan','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Ludo','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Cara a Cara','Pense em uma reunião de amigos em torno de uma mesa.'),
('Jogos de tabuleiro','Quebra-cabeça','Pense em uma reunião de amigos em torno de uma mesa.')
on conflict (category,word) do nothing;

create or replace function public.alibi_create_room(p_name text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_player public.alibi_players%rowtype;
  v_code text;
begin
  if p_name is null or char_length(trim(p_name)) not between 2 and 18 then
    raise exception 'O nome deve ter entre 2 e 18 caracteres.';
  end if;
  if p_token is null then raise exception 'Token de sessão inválido.'; end if;
  loop
    select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', floor(random()*32)::int + 1, 1), '')
      into v_code from generate_series(1,5);
    exit when not exists(select 1 from public.alibi_rooms where code=v_code);
  end loop;
  insert into public.alibi_rooms(code) values(v_code) returning * into v_room;
  insert into public.alibi_players(room_id,name,token,is_host)
    values(v_room.id,trim(p_name),p_token,true) returning * into v_player;
  return jsonb_build_object('code',v_room.code,'player_id',v_player.id);
end; $$;

create or replace function public.alibi_join_room(p_code text, p_name text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_player public.alibi_players%rowtype;
  v_count integer;
begin
  if p_name is null or char_length(trim(p_name)) not between 2 and 18 then
    raise exception 'O nome deve ter entre 2 e 18 caracteres.';
  end if;
  select * into v_room from public.alibi_rooms where code=upper(trim(p_code)) for update;
  if not found then raise exception 'Sala não encontrada. Confira o código.'; end if;
  if v_room.phase <> 'waiting' then raise exception 'Esta partida já começou.'; end if;
  select count(*) into v_count from public.alibi_players where room_id=v_room.id;
  if v_count >= 16 then raise exception 'Esta sala já atingiu o limite de 16 jogadores.'; end if;
  if exists(select 1 from public.alibi_players where room_id=v_room.id and lower(name)=lower(trim(p_name))) then
    raise exception 'Esse nome já está sendo usado na sala.';
  end if;
  insert into public.alibi_players(room_id,name,token) values(v_room.id,trim(p_name),p_token)
    returning * into v_player;
  return jsonb_build_object('code',v_room.code,'player_id',v_player.id);
end; $$;

create or replace function public.alibi_room_snapshot(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_me public.alibi_players%rowtype;
  v_players jsonb;
  v_count integer;
  v_has_voted boolean := false;
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found then raise exception 'Sessão inválida ou sala encerrada.'; end if;
  select * into v_me from public.alibi_players where room_id=v_room.id and token=p_token;
  select coalesce(jsonb_agg(jsonb_build_object('id',id,'name',name,'is_host',is_host) order by joined_at), '[]'::jsonb)
    into v_players from public.alibi_players where room_id=v_room.id;
  select count(*) into v_count from public.alibi_votes where room_id=v_room.id and round_no=v_room.current_round;
  select exists(select 1 from public.alibi_votes where room_id=v_room.id and round_no=v_room.current_round and voter_id=v_me.id)
    into v_has_voted;
  return jsonb_build_object(
    'code',v_room.code,'phase',v_room.phase,'current_round',v_room.current_round,
    'players',v_players,'vote_count',v_count,'has_voted',v_has_voted,'has_seen',(v_me.ready_round=v_room.current_round)
  );
end; $$;

create or replace function public.alibi_start_round(p_code text, p_token uuid, p_category text, p_impostors integer)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_word text;
  v_hint text;
  v_player_count integer;
  v_round integer;
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode iniciar a rodada.'; end if;
  if v_room.phase not in ('waiting','results') then raise exception 'A rodada atual ainda não terminou.'; end if;
  select count(*) into v_player_count from public.alibi_players where room_id=v_room.id;
  if v_player_count < 3 then raise exception 'São necessários pelo menos 3 jogadores.'; end if;
  if p_impostors < 1 or p_impostors > v_player_count-2 then raise exception 'Quantidade de impostores inválida.'; end if;
  if p_category is null or p_category='Aleatória' then
    select word,hint,category into v_word,v_hint,p_category from public.alibi_words order by random() limit 1;
  else
    select word,hint into v_word,v_hint from public.alibi_words where category=p_category order by random() limit 1;
  end if;
  if v_word is null then raise exception 'Não há palavras cadastradas nessa categoria.'; end if;
  v_round := v_room.current_round + 1;
  insert into public.alibi_round_assignments(room_id,round_no,player_id,word,hint,is_impostor)
    select v_room.id,v_round,p.id,v_word,v_hint,
      p.id in (select id from public.alibi_players where room_id=v_room.id order by random() limit p_impostors)
    from public.alibi_players p where p.room_id=v_room.id;
  update public.alibi_players set ready_round=v_round-1 where room_id=v_room.id;
  update public.alibi_rooms set phase='reveal',current_round=v_round,category=p_category where id=v_room.id;
  return jsonb_build_object('round',v_round,'phase','reveal');
end; $$;

create or replace function public.alibi_start_round_v2(
  p_code text, p_token uuid, p_categories text[], p_custom_words text[], p_impostors integer
)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_word text;
  v_category text;
  v_hint text;
  v_player_count integer;
  v_round integer;
  v_categories text[] := coalesce(p_categories, array[]::text[]);
  v_custom_words text[] := coalesce(p_custom_words, array[]::text[]);
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode iniciar a rodada.'; end if;
  if v_room.phase not in ('waiting','results') then raise exception 'A rodada atual ainda não terminou.'; end if;
  select count(*) into v_player_count from public.alibi_players where room_id=v_room.id;
  if v_player_count < 3 then raise exception 'São necessários pelo menos 3 jogadores.'; end if;
  if p_impostors < 1 or p_impostors > v_player_count-2 then raise exception 'Quantidade de impostores inválida.'; end if;
  if cardinality(v_categories)=0 and cardinality(v_custom_words)=0 then
    raise exception 'Escolha ao menos uma variedade ou adicione palavras personalizadas.';
  end if;

  with candidates as (
    select w.word,w.category,w.hint
      from public.alibi_words w
      where w.category = any(v_categories)
    union all
    select distinct trim(custom_word),'Personalizadas'::text,null::text
      from unnest(v_custom_words) as custom_words(custom_word)
      where char_length(trim(custom_word)) between 2 and 80
  )
  select word,category,
    coalesce(hint,
      case category
        when 'Videogames' then 'Pense em alguma referência do universo dos jogos, sem tentar definir o título.'
        when 'Famosos' then 'É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'
        when 'Desenhos e Animes' then 'Pense em uma referência de um universo animado que muita gente conhece.'
        when 'Filmes e Séries' then 'Pense em uma história ou produção que já entrou no repertório popular.'
        when 'Música' then 'Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'
        when 'Esportes' then 'Pense em uma situação ligada a partidas, competições ou torcida.'
        when 'Internet e Memes' then 'Pense em algo que circula em vídeos, piadas ou conversas online.'
        when 'Memes atuais (TikTok e X)' then 'Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'
        when 'Super-heróis' then 'Pense em histórias de personagens extraordinários e grandes conflitos.'
        when 'Mitologia' then 'Pense em uma referência de lendas antigas e histórias fantásticas.'
        when 'Jogos de tabuleiro' then 'Pense em uma reunião de amigos em torno de uma mesa.'
        when 'Personalizadas' then 'Pense em uma associação que tenha a ver com a palavra, sem descrevê-la literalmente.'
        else 'Pense em uma associação que combine com esse assunto.'
      end)
    into v_word,v_category,v_hint
    from candidates order by random() limit 1;

  if v_word is null then raise exception 'Não encontrei palavras nas variedades escolhidas.'; end if;
  v_round := v_room.current_round + 1;
  insert into public.alibi_round_assignments(room_id,round_no,player_id,word,hint,is_impostor)
    select v_room.id,v_round,p.id,v_word,v_hint,
      p.id in (select id from public.alibi_players where room_id=v_room.id order by random() limit p_impostors)
    from public.alibi_players p where p.room_id=v_room.id;
  update public.alibi_players set ready_round=v_round-1 where room_id=v_room.id;
  update public.alibi_rooms set phase='reveal',current_round=v_round,category=v_category where id=v_room.id;
  return jsonb_build_object('round',v_round,'phase','reveal','category',v_category);
end; $$;

revoke all on function public.alibi_start_round_v2(text,uuid,text[],text[],integer) from public;
grant execute on function public.alibi_start_round_v2(text,uuid,text[],text[],integer) to anon, authenticated;

create or replace function public.alibi_my_assignment(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_player public.alibi_players%rowtype;
  v_assignment public.alibi_round_assignments%rowtype;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found or v_room.current_round=0 or v_room.phase not in ('reveal','discussion') then
    raise exception 'A palavra ainda não foi distribuída.';
  end if;
  select * into v_player from public.alibi_players where room_id=v_room.id and token=p_token;
  select * into v_assignment from public.alibi_round_assignments
    where room_id=v_room.id and round_no=v_room.current_round and player_id=v_player.id;
  if not found then raise exception 'Papel não encontrado para esta rodada.'; end if;
  return jsonb_build_object('is_impostor',v_assignment.is_impostor,
    'word',case when v_assignment.is_impostor then null else v_assignment.word end,
    'hint',case when v_assignment.is_impostor then v_assignment.hint else null end,
    'category',v_room.category);
end; $$;

create or replace function public.alibi_mark_seen(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_player public.alibi_players%rowtype;
  v_ready integer;
  v_total integer;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found or v_room.phase <> 'reveal' then raise exception 'A etapa de revelação não está ativa.'; end if;
  select * into v_player from public.alibi_players where room_id=v_room.id and token=p_token;
  update public.alibi_players set ready_round=v_room.current_round where id=v_player.id;
  select count(*) filter (where ready_round=v_room.current_round), count(*)
    into v_ready,v_total from public.alibi_players where room_id=v_room.id;
  if v_ready=v_total then update public.alibi_rooms set phase='discussion' where id=v_room.id; end if;
  return jsonb_build_object('ready',v_ready,'total',v_total);
end; $$;

create or replace function public.alibi_set_phase(p_code text, p_token uuid, p_phase text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_votes integer;
  v_players integer;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode alterar a etapa.'; end if;
  if p_phase='voting' and v_room.phase='discussion' then
    update public.alibi_rooms set phase='voting' where id=v_room.id;
  elsif p_phase='results' and v_room.phase='voting' then
    select count(*) into v_votes from public.alibi_votes where room_id=v_room.id and round_no=v_room.current_round;
    select count(*) into v_players from public.alibi_players where room_id=v_room.id;
    if v_votes<>v_players then raise exception 'Aguarde todos os jogadores votarem.'; end if;
    update public.alibi_rooms set phase='results' where id=v_room.id;
  elsif p_phase='waiting' and v_room.phase='results' then
    update public.alibi_rooms set phase='waiting' where id=v_room.id;
  else
    raise exception 'Transição de etapa inválida.';
  end if;
  return jsonb_build_object('phase',p_phase);
end; $$;

create or replace function public.alibi_submit_vote(p_code text, p_token uuid, p_target uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_voter public.alibi_players%rowtype;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found or v_room.phase <> 'voting' then raise exception 'A votação não está aberta.'; end if;
  select * into v_voter from public.alibi_players where room_id=v_room.id and token=p_token;
  if not exists(select 1 from public.alibi_players where id=p_target and room_id=v_room.id) then
    raise exception 'Jogador escolhido não pertence a esta sala.';
  end if;
  if v_voter.id=p_target then raise exception 'Você não pode votar em si mesmo.'; end if;
  insert into public.alibi_votes(room_id,round_no,voter_id,target_id)
    values(v_room.id,v_room.current_round,v_voter.id,p_target)
    on conflict(room_id,round_no,voter_id) do update set target_id=excluded.target_id,created_at=now();
  return jsonb_build_object('saved',true);
end; $$;

create or replace function public.alibi_results(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_word text;
  v_players jsonb;
  v_votes jsonb;
  v_max integer;
  v_group_won boolean;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found or v_room.phase <> 'results' then raise exception 'O resultado ainda não foi liberado.'; end if;
  select word into v_word from public.alibi_round_assignments
    where room_id=v_room.id and round_no=v_room.current_round limit 1;
  select coalesce(jsonb_agg(jsonb_build_object('id',p.id,'name',p.name,'is_impostor',a.is_impostor) order by p.joined_at),'[]'::jsonb)
    into v_players from public.alibi_players p join public.alibi_round_assignments a
    on a.player_id=p.id and a.room_id=v_room.id and a.round_no=v_room.current_round
    where p.room_id=v_room.id;
  with counts as (
    select p.id,p.name,count(v.voter_id)::integer as votes,
      coalesce(bool_or(a.is_impostor),false) as is_impostor
    from public.alibi_players p
    left join public.alibi_votes v on v.target_id=p.id and v.room_id=v_room.id and v.round_no=v_room.current_round
    left join public.alibi_round_assignments a on a.player_id=p.id and a.room_id=v_room.id and a.round_no=v_room.current_round
    where p.room_id=v_room.id group by p.id,p.name
  )
  select coalesce(jsonb_agg(jsonb_build_object('name',name,'count',votes) order by votes desc,name),'[]'::jsonb),
    coalesce(max(votes),0),
    not exists(select 1 from counts c where c.votes=(select max(votes) from counts) and not c.is_impostor)
    and exists(select 1 from counts c where c.votes=(select max(votes) from counts) and c.is_impostor)
    and not exists(select 1 from counts c where c.is_impostor and c.votes<(select max(votes) from counts))
    into v_votes,v_max,v_group_won from counts;
  return jsonb_build_object('word',v_word,'category',v_room.category,'players',v_players,
    'votes',v_votes,'group_won',v_group_won);
end; $$;

create or replace function public.alibi_leave_room(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_player public.alibi_players%rowtype;
  v_next public.alibi_players%rowtype;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  if v_room.phase not in ('waiting','results') then
    raise exception 'Não é possível sair durante uma rodada em andamento.';
  end if;
  select * into v_player from public.alibi_players where room_id=v_room.id and token=p_token;
  delete from public.alibi_players where id=v_player.id;
  select * into v_next from public.alibi_players where room_id=v_room.id order by joined_at limit 1;
  if not found then
    delete from public.alibi_rooms where id=v_room.id;
  elsif v_player.is_host then
    update public.alibi_players set is_host=false where room_id=v_room.id;
    update public.alibi_players set is_host=true where id=v_next.id;
  end if;
  return jsonb_build_object('left',true);
end; $$;

revoke all on function public.alibi_create_room(text,uuid) from public;
revoke all on function public.alibi_join_room(text,text,uuid) from public;
revoke all on function public.alibi_room_snapshot(text,uuid) from public;
revoke all on function public.alibi_start_round(text,uuid,text,integer) from public;
revoke all on function public.alibi_my_assignment(text,uuid) from public;
revoke all on function public.alibi_mark_seen(text,uuid) from public;
revoke all on function public.alibi_set_phase(text,uuid,text) from public;
revoke all on function public.alibi_submit_vote(text,uuid,uuid) from public;
revoke all on function public.alibi_results(text,uuid) from public;
revoke all on function public.alibi_leave_room(text,uuid) from public;

grant execute on function public.alibi_create_room(text,uuid) to anon, authenticated;
grant execute on function public.alibi_join_room(text,text,uuid) to anon, authenticated;
grant execute on function public.alibi_room_snapshot(text,uuid) to anon, authenticated;
grant execute on function public.alibi_start_round(text,uuid,text,integer) to anon, authenticated;
grant execute on function public.alibi_my_assignment(text,uuid) to anon, authenticated;
grant execute on function public.alibi_mark_seen(text,uuid) to anon, authenticated;
grant execute on function public.alibi_set_phase(text,uuid,text) to anon, authenticated;
grant execute on function public.alibi_submit_vote(text,uuid,uuid) to anon, authenticated;
grant execute on function public.alibi_results(text,uuid) to anon, authenticated;
grant execute on function public.alibi_leave_room(text,uuid) to anon, authenticated;



-- ÁLIBI · eliminações sucessivas dentro da mesma rodada
alter table public.alibi_players add column if not exists is_eliminated boolean not null default false;
alter table public.alibi_rooms add column if not exists elimination_no integer not null default 1;
alter table public.alibi_rooms add column if not exists last_eliminated_player_id uuid;
alter table public.alibi_rooms add column if not exists last_vote_tied boolean not null default false;
alter table public.alibi_rooms add column if not exists winner text;
alter table public.alibi_votes add column if not exists vote_no integer not null default 1;
alter table public.alibi_votes drop constraint if exists alibi_votes_pkey;
alter table public.alibi_votes add constraint alibi_votes_pkey primary key(room_id,round_no,vote_no,voter_id);

create or replace function public.alibi_start_round_v2(
  p_code text, p_token uuid, p_categories text[], p_custom_words text[], p_impostors integer
)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_word text;
  v_category text;
  v_hint text;
  v_player_count integer;
  v_round integer;
  v_categories text[] := coalesce(p_categories, array[]::text[]);
  v_custom_words text[] := coalesce(p_custom_words, array[]::text[]);
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode iniciar a rodada.'; end if;
  if v_room.phase not in ('waiting','results') then raise exception 'A rodada atual ainda não terminou.'; end if;
  select count(*) into v_player_count from public.alibi_players where room_id=v_room.id;
  if v_player_count < 3 then raise exception 'São necessários pelo menos 3 jogadores.'; end if;
  if p_impostors < 1 or p_impostors > v_player_count-2 then raise exception 'Quantidade de impostores inválida.'; end if;
  if cardinality(v_categories)=0 and cardinality(v_custom_words)=0 then
    raise exception 'Escolha ao menos uma variedade ou adicione palavras personalizadas.';
  end if;

  with candidates as (
    select w.word,w.category,w.hint
      from public.alibi_words w
      where w.category = any(v_categories)
    union all
    select distinct trim(custom_word),'Personalizadas'::text,null::text
      from unnest(v_custom_words) as custom_words(custom_word)
      where char_length(trim(custom_word)) between 2 and 80
  )
  select word,category,
    coalesce(hint,
      case category
        when 'Videogames' then 'Pense em alguma referência do universo dos jogos, sem tentar definir o título.'
        when 'Famosos' then 'É um nome conhecido que pode surgir em conversas sobre entretenimento ou atualidades.'
        when 'Desenhos e Animes' then 'Pense em uma referência de um universo animado que muita gente conhece.'
        when 'Filmes e Séries' then 'Pense em uma história ou produção que já entrou no repertório popular.'
        when 'Música' then 'Pense em algo que pode aparecer em playlists, shows ou conversas sobre música.'
        when 'Esportes' then 'Pense em uma situação ligada a partidas, competições ou torcida.'
        when 'Internet e Memes' then 'Pense em algo que circula em vídeos, piadas ou conversas online.'
        when 'Memes atuais (TikTok e X)' then 'Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'
        when 'Super-heróis' then 'Pense em histórias de personagens extraordinários e grandes conflitos.'
        when 'Mitologia' then 'Pense em uma referência de lendas antigas e histórias fantásticas.'
        when 'Jogos de tabuleiro' then 'Pense em uma reunião de amigos em torno de uma mesa.'
        when 'Personalizadas' then 'Pense em uma associação que tenha a ver com a palavra, sem descrevê-la literalmente.'
        else 'Pense em uma associação que combine com esse assunto.'
      end)
    into v_word,v_category,v_hint
    from candidates order by random() limit 1;

  if v_word is null then raise exception 'Não encontrei palavras nas variedades escolhidas.'; end if;
  v_round := v_room.current_round + 1;
  insert into public.alibi_round_assignments(room_id,round_no,player_id,word,hint,is_impostor)
    select v_room.id,v_round,p.id,v_word,v_hint,
      p.id in (select id from public.alibi_players where room_id=v_room.id order by random() limit p_impostors)
    from public.alibi_players p where p.room_id=v_room.id;
  update public.alibi_players set ready_round=v_round-1, is_eliminated=false where room_id=v_room.id;
  update public.alibi_rooms set phase='reveal',current_round=v_round,category=v_category,
    elimination_no=1,last_eliminated_player_id=null,last_vote_tied=false,winner=null where id=v_room.id;
  return jsonb_build_object('round',v_round,'phase','reveal','category',v_category);
end; $$;


create or replace function public.alibi_room_snapshot(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_me public.alibi_players%rowtype;
  v_players jsonb;
  v_count integer;
  v_alive integer;
  v_has_voted boolean := false;
  v_last_name text;
  v_last_is_impostor boolean;
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found then raise exception 'Sessão inválida ou sala encerrada.'; end if;
  select * into v_me from public.alibi_players where room_id=v_room.id and token=p_token;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id',p.id,'name',p.name,'is_host',p.is_host,'is_eliminated',p.is_eliminated,
      'is_impostor',case when p.is_eliminated then a.is_impostor else null end
    ) order by p.joined_at), '[]'::jsonb)
    into v_players
    from public.alibi_players p
    left join public.alibi_round_assignments a
      on a.room_id=v_room.id and a.round_no=v_room.current_round and a.player_id=p.id
    where p.room_id=v_room.id;
  select count(*) into v_alive from public.alibi_players
    where room_id=v_room.id and not is_eliminated;
  select count(*) into v_count
    from public.alibi_votes v join public.alibi_players p on p.id=v.voter_id
    where v.room_id=v_room.id and v.round_no=v_room.current_round
      and v.vote_no=v_room.elimination_no and not p.is_eliminated;
  select exists(select 1 from public.alibi_votes
    where room_id=v_room.id and round_no=v_room.current_round
      and vote_no=v_room.elimination_no and voter_id=v_me.id)
    into v_has_voted;
  if v_room.last_eliminated_player_id is not null then
    select p.name,a.is_impostor into v_last_name,v_last_is_impostor
      from public.alibi_players p
      left join public.alibi_round_assignments a
        on a.room_id=v_room.id and a.round_no=v_room.current_round and a.player_id=p.id
      where p.id=v_room.last_eliminated_player_id and p.room_id=v_room.id;
  end if;
  return jsonb_build_object(
    'code',v_room.code,'phase',v_room.phase,'current_round',v_room.current_round,
    'players',v_players,'vote_count',v_count,'alive_count',v_alive,'has_voted',v_has_voted,
    'has_seen',(v_me.ready_round=v_room.current_round),'me_eliminated',v_me.is_eliminated,
    'elimination_no',v_room.elimination_no,'last_eliminated_name',v_last_name,
    'last_eliminated_is_impostor',v_last_is_impostor,'last_vote_tied',v_room.last_vote_tied
  );
end; $$;

create or replace function public.alibi_set_phase(p_code text, p_token uuid, p_phase text)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_players integer;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode alterar a etapa.'; end if;
  if p_phase='voting' and v_room.phase='discussion' then
    select count(*) into v_players from public.alibi_players where room_id=v_room.id and not is_eliminated;
    if v_players < 2 then raise exception 'Não há jogadores suficientes para uma nova votação.'; end if;
    update public.alibi_rooms set phase='voting' where id=v_room.id;
  elsif p_phase='waiting' and v_room.phase='results' then
    update public.alibi_rooms set phase='waiting' where id=v_room.id;
  else
    raise exception 'Transição de etapa inválida.';
  end if;
  return jsonb_build_object('phase',p_phase);
end; $$;

create or replace function public.alibi_submit_vote(p_code text, p_token uuid, p_target uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_voter public.alibi_players%rowtype;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found or v_room.phase <> 'voting' then raise exception 'A votação não está aberta.'; end if;
  select * into v_voter from public.alibi_players where room_id=v_room.id and token=p_token;
  if v_voter.is_eliminated then raise exception 'Jogadores eliminados não podem votar.'; end if;
  if not exists(select 1 from public.alibi_players where id=p_target and room_id=v_room.id and not is_eliminated) then
    raise exception 'O jogador escolhido não está mais na partida.'; end if;
  if v_voter.id=p_target then raise exception 'Você não pode votar em si mesmo.'; end if;
  insert into public.alibi_votes(room_id,round_no,vote_no,voter_id,target_id)
    values(v_room.id,v_room.current_round,v_room.elimination_no,v_voter.id,p_target)
    on conflict(room_id,round_no,vote_no,voter_id) do update
      set target_id=excluded.target_id,created_at=now();
  return jsonb_build_object('saved',true);
end; $$;

create or replace function public.alibi_resolve_vote(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_host public.alibi_players%rowtype;
  v_alive integer;
  v_votes integer;
  v_top_count integer;
  v_max_votes integer;
  v_eliminated uuid;
  v_name text;
  v_is_impostor boolean;
  v_remaining_impostors integer;
  v_remaining_innocents integer;
  v_winner text;
begin
  select r.* into v_room from public.alibi_rooms r
    join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token for update of r;
  if not found then raise exception 'Sala não encontrada.'; end if;
  select * into v_host from public.alibi_players where room_id=v_room.id and token=p_token;
  if not v_host.is_host then raise exception 'Somente o anfitrião pode revelar a eliminação.'; end if;
  if v_room.phase <> 'voting' then raise exception 'A votação não está aberta.'; end if;
  select count(*) into v_alive from public.alibi_players where room_id=v_room.id and not is_eliminated;
  select count(*) into v_votes from public.alibi_votes v
    join public.alibi_players p on p.id=v.voter_id
    where v.room_id=v_room.id and v.round_no=v_room.current_round
      and v.vote_no=v_room.elimination_no and not p.is_eliminated;
  if v_votes <> v_alive then raise exception 'Aguarde todos os jogadores ativos votarem.'; end if;

  with tally as (
    select p.id,count(v.voter_id)::integer as votes
      from public.alibi_players p
      left join public.alibi_votes v on v.room_id=v_room.id and v.round_no=v_room.current_round
        and v.vote_no=v_room.elimination_no and v.voter_id=p.id
      where p.room_id=v_room.id and not p.is_eliminated
      group by p.id
  )
  select max(votes),count(*) filter(where votes=(select max(votes) from tally))
    into v_max_votes,v_top_count from tally;
  if v_top_count <> 1 then
    update public.alibi_rooms set phase='discussion',elimination_no=elimination_no+1,
      last_eliminated_player_id=null,last_vote_tied=true,winner=null where id=v_room.id;
    return jsonb_build_object('tie',true,'phase','discussion');
  end if;

  with tally as (
    select p.id,count(v.voter_id)::integer as votes
      from public.alibi_players p
      left join public.alibi_votes v on v.room_id=v_room.id and v.round_no=v_room.current_round
        and v.vote_no=v_room.elimination_no and v.voter_id=p.id
      where p.room_id=v_room.id and not p.is_eliminated group by p.id
  )
  select id into v_eliminated from tally where votes=v_max_votes limit 1;
  select name into v_name from public.alibi_players where id=v_eliminated;
  select is_impostor into v_is_impostor from public.alibi_round_assignments
    where room_id=v_room.id and round_no=v_room.current_round and player_id=v_eliminated;
  update public.alibi_players set is_eliminated=true where id=v_eliminated and room_id=v_room.id;

  select count(*) filter(where a.is_impostor),count(*) filter(where not a.is_impostor)
    into v_remaining_impostors,v_remaining_innocents
    from public.alibi_players p
    join public.alibi_round_assignments a on a.room_id=v_room.id
      and a.round_no=v_room.current_round and a.player_id=p.id
    where p.room_id=v_room.id and not p.is_eliminated;
  if v_remaining_impostors=0 then v_winner='group';
  elsif v_remaining_impostors>=v_remaining_innocents then v_winner='impostors';
  else v_winner=null;
  end if;
  update public.alibi_rooms set
    phase=case when v_winner is null then 'discussion' else 'results' end,
    elimination_no=elimination_no+1,last_eliminated_player_id=v_eliminated,
    last_vote_tied=false,winner=v_winner
    where id=v_room.id;
  return jsonb_build_object('tie',false,'eliminated_id',v_eliminated,'eliminated_name',v_name,
    'eliminated_is_impostor',v_is_impostor,'winner',v_winner,
    'phase',case when v_winner is null then 'discussion' else 'results' end);
end; $$;

create or replace function public.alibi_results(p_code text, p_token uuid)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_room public.alibi_rooms%rowtype;
  v_word text;
  v_players jsonb;
  v_votes jsonb;
  v_last_name text;
  v_last_is_impostor boolean;
begin
  select r.* into v_room from public.alibi_rooms r join public.alibi_players p on p.room_id=r.id
    where r.code=upper(trim(p_code)) and p.token=p_token;
  if not found or v_room.phase <> 'results' then raise exception 'O resultado ainda não foi liberado.'; end if;
  select word into v_word from public.alibi_round_assignments
    where room_id=v_room.id and round_no=v_room.current_round limit 1;
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',p.id,'name',p.name,'is_impostor',a.is_impostor,'is_eliminated',p.is_eliminated
    ) order by p.joined_at),'[]'::jsonb)
    into v_players from public.alibi_players p join public.alibi_round_assignments a
      on a.player_id=p.id and a.room_id=v_room.id and a.round_no=v_room.current_round
    where p.room_id=v_room.id;
  select coalesce(jsonb_agg(jsonb_build_object('name',t.name,'count',t.votes)
    order by t.votes desc,t.name),'[]'::jsonb)
    into v_votes from (
      select p.name,count(v.voter_id)::integer as votes
      from public.alibi_players p
      left join public.alibi_votes v on v.target_id=p.id and v.room_id=v_room.id
        and v.round_no=v_room.current_round and v.vote_no=v_room.elimination_no-1
      where p.room_id=v_room.id group by p.id,p.name
    ) t;
  if v_room.last_eliminated_player_id is not null then
    select p.name,a.is_impostor into v_last_name,v_last_is_impostor
      from public.alibi_players p join public.alibi_round_assignments a
        on a.player_id=p.id and a.room_id=v_room.id and a.round_no=v_room.current_round
      where p.id=v_room.last_eliminated_player_id;
  end if;
  return jsonb_build_object('word',v_word,'category',v_room.category,'players',v_players,
    'votes',v_votes,'winner',v_room.winner,'group_won',(v_room.winner='group'),
    'impostors_won',(v_room.winner='impostors'),'last_eliminated_name',v_last_name,
    'last_eliminated_is_impostor',v_last_is_impostor);
end; $$;

revoke all on function public.alibi_room_snapshot(text,uuid) from public;
revoke all on function public.alibi_start_round_v2(text,uuid,text[],text[],integer) from public;
revoke all on function public.alibi_set_phase(text,uuid,text) from public;
revoke all on function public.alibi_submit_vote(text,uuid,uuid) from public;
revoke all on function public.alibi_resolve_vote(text,uuid) from public;
revoke all on function public.alibi_results(text,uuid) from public;

grant execute on function public.alibi_room_snapshot(text,uuid) to anon, authenticated;
grant execute on function public.alibi_start_round_v2(text,uuid,text[],text[],integer) to anon, authenticated;
grant execute on function public.alibi_set_phase(text,uuid,text) to anon, authenticated;
grant execute on function public.alibi_submit_vote(text,uuid,uuid) to anon, authenticated;
grant execute on function public.alibi_resolve_vote(text,uuid) to anon, authenticated;
grant execute on function public.alibi_results(text,uuid) to anon, authenticated;

delete from public.alibi_words where category in ('Memes brasileiros','Memes atuais (TikTok e X)');

insert into public.alibi_words(category,word,hint) values
('Memes atuais (TikTok e X)','Morango Cravejado','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Moranguete','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Abacatudo','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Bananildo','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Memes do Haaland','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Haaland e Vini Jr. em As Branquelas','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Doobie Scoot Canoe','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','2026 é o novo 2016','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Six Seven','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Passinho do Jamal','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Se toca, Babu!','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Panquequinha de banana','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Risada da Sarah Andrade','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Endrickfobia','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Será?','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Caldo das amigas em Copacabana','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Juliana Paes esperando a nota','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Samba culposo','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Amei, amei','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Deslumbrante, criativa, marcante, curiosa','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Aproveita que eu tô brigado','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Inimigos do desemprego','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Look pra festa no bar do Marcelo','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','O que tem no carro? O Pingo Doce','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Explode!','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.'),
('Memes atuais (TikTok e X)','Dua Lipa ganha tudo em triplo','Pense em uma trend, frase ou personagem que circulou em vídeos curtos e posts e virou referência compartilhada.')
on conflict(category,word) do update set hint=excluded.hint;
