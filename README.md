# ÁLIBI

**Ninguém é inocente.** Um jogo social de palavras, blefe e investigação.

Aplicação web estática, em português, responsiva para celular e computador.

## O que já existe

### Modo presencial
- Configuração de 3 a 16 jogadores por nome.
- Escolha de impostores, deixando pelo menos 2 inocentes.
- 16 variedades com mais de 330 palavras e referências: animais, comidas, objetos, lugares, profissões, videogames, famosos, desenhos e animes, filmes e séries, música, esportes, internet e memes, memes brasileiros, super-heróis, mitologia e jogos de tabuleiro.
- Seleção de várias categorias ao mesmo tempo ou mistura de todas.
- Campo de palavras personalizadas sem quantidade fixa de linhas, incluído no sorteio daquela partida.
- Revelação individual e sigilosa, passando um único celular.
- Pista contextual indireta para o impostor, sem entregar a palavra.
- Lista fixa dos sete participantes (Nick, Abraão, Italo, Dirceu, Ellen, Gustavo e Celestino), todos selecionados inicialmente; basta desmarcar quem não estiver presente.
- Discussão com temporizador.
- Votação individual no mesmo aparelho, com apenas jogadores ativos votando.
- Cada eliminado revela se era inocente ou impostor e não participa das próximas votações.
- A mesma palavra e os mesmos papéis continuam durante as eliminações sucessivas.
- Empate não elimina ninguém; a discussão e a votação são repetidas.
- O grupo vence ao eliminar todos os impostores. Os impostores vencem quando ficam em número igual ou maior que os inocentes restantes.
- Resultado final com palavra, papéis e contagem de votos.
- A partida só termina quando a votação identifica todos os impostores sem empate com inocentes. Se o grupo votar em um inocente ou houver empate, todos permanecem e uma nova rodada começa com palavra e papéis sorteados novamente.

O site inclui um service worker e um manifesto instalável. Depois da primeira visita com internet e do cache inicial dos arquivos, o modo presencial pode ser aberto offline; ele não precisa de conta.

### Modo online
A interface e as chamadas de sala estão implementadas. Para ativar partidas entre aparelhos, conecte um projeto Supabase. O sorteio online usa a função alibi_start_round_v2, que aceita diversas categorias e palavras personalizadas:

- Salas privadas com código de 5 caracteres.
- Entrada de participantes pelo próprio celular ou computador.
- Distribuição individual dos papéis a partir de várias categorias escolhidas pelo anfitrião.
- Palavras personalizadas enviadas pelo anfitrião e usadas apenas naquela rodada.
- Pista secreta e contextual entregue somente ao impostor.
- Sincronização das etapas por consulta periódica ao banco.
- Votos privados em ciclos sucessivos de eliminação, com revelação individual do papel de cada eliminado e continuidade da mesma rodada até uma das equipes vencer.

As atribuições ficam em tabelas sem acesso direto pelo navegador. O cliente usa funções RPC com token individual; a função de atribuição retorna a palavra somente para quem não é impostor.

## Publicar no GitHub Pages

1. No GitHub, abra **Settings → Pages**.
2. Em **Build and deployment**, selecione **Deploy from a branch**.
3. Escolha a branch **main** e a pasta **/(root)**, depois salve.
4. O site ficará disponível em https://nickebel.github.io/alibi/ após a publicação.

## Ativar o modo online com Supabase

1. Crie um projeto em https://supabase.com/.
2. Abra **SQL Editor → New query**.
3. Sempre que houver atualização no banco, copie todo o conteúdo atual de supabase/schema.sql, execute no SQL Editor e aguarde a confirmação. O script atualiza as pistas existentes.
4. Em **Project Settings → API**, copie a **Project URL** e a chave **anon / publishable**. Não use service_role.
5. Edite config.js e preencha:

    window.ALIBI_CONFIG = {
      supabaseUrl: "https://SEU-PROJETO.supabase.co",
      supabaseAnonKey: "SUA_CHAVE_ANON"
    };

6. Faça commit e aguarde o GitHub Pages publicar a atualização.

A chave anon/publishable é destinada ao cliente público. **Nunca coloque uma chave service_role no site.**

## Estrutura

- index.html — estrutura da página e bibliotecas.
- styles.css — identidade visual escura, responsiva e acessível.
- app.js — fluxo presencial e integração com as salas online.
- config.js — configuração pública do Supabase.
- favicon.svg — ícone do ÁLIBI.
- supabase/schema.sql — tabelas, palavras e funções RPC.

## Observações

- O jogo presencial guarda o estado apenas na memória da aba. Atualizar ou fechar a página encerra a partida local.
- O cache offline depende de uma primeira visita online para instalar o service worker e guardar os arquivos.
- O modo online depende da configuração do Supabase e de internet nos dispositivos.
- O código da sala e o token de sessão são credenciais de acesso à partida. Não compartilhe o token de ninguém.
- O banco não fornece leitura direta das tabelas para anon/authenticated; as operações passam pelas funções RPC do schema.
