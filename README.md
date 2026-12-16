# BellaGestão

Sistema web de gestão para profissionais da beleza, com identidade visual feminina, delicada e moderna. Interface responsiva para computador e celular.

## Recursos implementados

- Cadastro e login com e-mail e senha pelo Supabase Auth.
- Perfil profissional e página pública personalizável, com endereço, apresentação, tema e cor principal.
- Cadastro, edição e exclusão de clientes.
- Cadastro, edição, ativação/desativação e exclusão de serviços, com preço e duração.
- Agenda de atendimentos com criação, edição, exclusão e alteração de status.
- Atualização do telefone da cliente ao editar o telefone no agendamento.
- Criação de recebível ao concluir um atendimento, evitando duplicidade por agendamento.
- Lançamentos financeiros com edição, exclusão e marcação de pagamento.
- Cadastro e edição de produtos, alerta de estoque mínimo e movimentações de entrada, saída e ajuste.
- Histórico de movimentações de estoque preservado; produto com histórico não pode ser apagado.
- Configuração de horários de atendimento por dia da semana.
- Link público para solicitação de agendamento, com validação de serviço, horário, conflitos e limite de solicitações.
- Mensagem de saudação personalizável para WhatsApp Business, com substituição automática de `{link}`.
- Painel do proprietário para visão geral de profissionais e assinaturas.
- Isolamento dos registros privados por conta com Row Level Security (RLS).

## Banco de dados

Projeto Supabase: BellaGestão, região South America (São Paulo).

Tabelas principais:
- `profiles`
- `clients`
- `services`
- `appointments`
- `financial_entries`
- `inventory_products`
- `inventory_movements`
- `business_pages`
- `business_hours`
- `subscriptions`
- `platform_admins`

As tabelas públicas de dados do aplicativo têm RLS habilitado. As operações de estoque usam a função transacional de movimentação para manter o saldo e o histórico consistentes.

Migrações do banco ficam em `supabase/migrations/`.

## Executar localmente

O frontend é estático e usa módulos ES. Sirva a pasta por um servidor HTTP (não abra o HTML diretamente como arquivo). A biblioteca Supabase JS está fixada via esm.sh em `app.js`.

A URL do projeto e a chave **publishable** estão configuradas no frontend. Nunca adicione uma chave `service_role` ou outra chave secreta ao navegador ou ao GitHub.

## Publicação na Vercel

Importe este repositório GitHub na Vercel:
`gustavoalexenglishcoach-afk/Bellagest-o`.

Configuração esperada:
- Framework Preset: Other
- Root Directory: `./`
- Build Command: vazio / não definido
- Output Directory: `./`
- Install Command: vazio / não definido

O projeto é composto por `index.html`, `app.js` e `booking.js`; não requer etapa de build.

## Validação pendente

- Testar cadastro, login, recuperação de senha e confirmação de e-mail no domínio final.
- Testar os fluxos completos de edição e exclusão com uma conta de teste.
- Testar agendamento público em celular e computador, inclusive horários concorrentes.
- Confirmar o domínio e o deploy de produção na Vercel.

Os testes funcionais ponta a ponta e a publicação final precisam ser confirmados no ambiente hospedado; a presença dos recursos no código não substitui esses testes.
