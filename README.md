# Credenciamento Alagoano 2027 — FAF

Sistema público para os clubes solicitarem credenciais do Campeonato Alagoano 2027.

- **`index.html`** — formulário público. O clube escolhe o nome na lista (o escudo já vem pronto), informa responsável e contato e adiciona nome, função e foto de cada pessoa.
- **`admin.html`** — painel da FAF (login). Lista credenciados e pedidos de vagas extras em tempo real, aprova/recusa e baixa CSV.
- **Limite:** cada clube tem **10 credenciais livres**. Ao chegar no limite, aparece o botão **Solicitar mais vagas**. Quando a FAF aprova o pedido no painel, o limite do clube sobe sozinho. O limite é checado no banco, não só na tela. Credenciados recusados liberam a vaga.
- Fotos e dados ficam no **Supabase** (banco + armazenamento privado). O site é estático, publicado pelo **GitHub Pages**.

## Configuração (uma vez)

1. **Supabase:** projeto `credenciamento-alagoano-2027` (org faftv-ops) já criado e com o `schema.sql` aplicado.
2. **Equipe FAF:** em *Authentication → Users*, adicione os e-mails de quem vai usar o painel. Em *Authentication → Providers → Email*, desative "Allow new users to sign up" para ninguém criar conta sozinho.
3. **Chaves:** em *Project Settings → API*, copie a *Project URL* e a *anon public key* para `config.js`. A anon key é pública por natureza; a segurança está nas regras do `schema.sql` (o público só consegue inserir, nunca ler).
4. **Tempo real no painel:** em *Database → Replication*, ative as tabelas `credenciados` e `pedidos_extra`.
5. **GitHub Pages:** publicado a partir da branch `main`, pasta raiz. Cada alteração na `main` atualiza o site.

## Clubes

Os clubes e escudos estão em `schema.sql` (tabela `clubes`) e `escudo-<slug>.png`. Para incluir um clube: adicione a linha na tabela e o PNG com o mesmo `slug`. Para dar um limite diferente a um clube, edite a coluna `limite` no Supabase.

## Credenciais impressas

O CSV do painel traz nome, função, clube e o caminho da foto. A partir dele são geradas as credenciais 60×80 mm (amarela, escudo do clube, zonas 1 a 4).
