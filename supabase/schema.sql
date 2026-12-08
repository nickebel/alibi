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
    when 'Girafa' then 'Tem um pescoço enorme e gosta de folhas altas.'
    when 'Pinguim' then 'É uma ave que não voa e vive em lugares gelados.'
    when 'Golfinho' then 'É um mamífero marinho conhecido por sua inteligência.'
    when 'Coruja' then 'É uma ave muito associada à noite.'
    when 'Canguru' then 'Carrega o filhote em uma bolsa na barriga.'
    when 'Tubarão' then 'É um predador que vive no mar.'
    when 'Polvo' then 'Tem oito braços e vive no oceano.'
    when 'Raposa' then 'É conhecida por ser esperta e ter uma cauda comprida.'
    when 'Tartaruga' then 'Tem um casco que protege seu corpo.'
    when 'Abelha' then 'Vive em colmeias e produz algo doce.'
    when 'Lasanha' then 'É feita com camadas e costuma ir ao forno.'
    when 'Brigadeiro' then 'É um docinho muito comum em festas brasileiras.'
    when 'Acarajé' then 'É uma comida baiana feita com feijão-fradinho.'
    when 'Pipoca' then 'É um lanche feito a partir de grãos que estouram.'
    when 'Sushi' then 'É um prato japonês muito conhecido.'
    when 'Coxinha' then 'É um salgado brasileiro geralmente recheado com frango.'
    when 'Tapioca' then 'É feita com goma e pode ter recheios doces ou salgados.'
    when 'Hambúrguer' then 'Costuma ser montado em um pão redondo.'
    when 'Feijoada' then 'É um prato brasileiro feito com feijão e carnes.'
    when 'Sorvete' then 'É uma sobremesa gelada.'
    when 'Guarda-chuva' then 'É usado quando o tempo fecha e começa a cair água.'
    when 'Abajur' then 'Fica em mesas e cria uma iluminação suave.'
    when 'Relógio' then 'Ajuda a acompanhar as horas.'
    when 'Tesoura' then 'Tem duas lâminas que se encontram para cortar.'
    when 'Mochila' then 'É carregada nas costas e guarda objetos.'
    when 'Espelho' then 'Mostra a imagem de quem está à sua frente.'
    when 'Lanterna' then 'Ajuda a enxergar quando falta luz.'
    when 'Câmera' then 'Registra momentos em fotos ou vídeos.'
    when 'Garrafa' then 'Serve para guardar e transportar líquidos.'
    when 'Fone' then 'É usado para ouvir áudio sem precisar de alto-falantes.'
    when 'Biblioteca' then 'É um lugar cheio de livros para consulta ou empréstimo.'
    when 'Aeroporto' then 'É onde as pessoas embarcam e desembarcam de aviões.'
    when 'Praia' then 'Tem areia, mar e costuma atrair visitantes.'
    when 'Hospital' then 'É um local de atendimento e cuidados médicos.'
    when 'Museu' then 'Guarda objetos históricos, artísticos ou científicos.'
    when 'Cinema' then 'É um lugar onde as pessoas assistem a filmes.'
    when 'Floresta' then 'É uma área extensa com muitas árvores e animais.'
    when 'Estádio' then 'Recebe grandes eventos esportivos.'
    when 'Castelo' then 'É uma construção antiga associada a reis e rainhas.'
    when 'Escola' then 'É onde os alunos estudam e aprendem.'
    when 'Astronauta' then 'Trabalha em missões fora da Terra.'
    when 'Detetive' then 'Investiga casos e procura pistas.'
    when 'Chef' then 'Comanda uma cozinha e cria pratos.'
    when 'Bombeiro' then 'Atende emergências e combate incêndios.'
    when 'Arquiteto' then 'Planeja espaços e projetos de construções.'
    when 'Mágico' then 'Faz apresentações com truques e ilusões.'
    when 'Fotógrafo' then 'Registra imagens usando uma câmera.'
    when 'Piloto' then 'Comanda uma aeronave.'
    when 'Juiz' then 'Tem a função de decidir questões em um tribunal.'
    when 'Cientista' then 'Investiga perguntas e realiza experimentos.'
    else 'Pense em uma característica ou associação relacionada à palavra.'
  end
where hint is null;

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
    not exists(select 1 from counts c where c.is_impostor and c.votes=(select max(votes) from counts))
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

