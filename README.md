# BellaGestão

Aplicativo de gestão para profissionais da beleza, com identidade visual feminina, delicada e moderna.

## O que já está conectado

- Cadastro e login com e-mail e senha pelo Supabase Auth.
- Perfil profissional básico.
- Cadastro real de clientes.
- Cadastro de serviços com preço e duração.
- Agenda de atendimentos, com alteração de status.
- Ao marcar um atendimento como concluído, o sistema cria um recebível vinculado ao atendimento (se ainda não existir).
- Lançamentos financeiros e ação para marcar como pago/recebido.
- Cadastro de produtos, alertas de estoque mínimo e movimentações de entrada/saída/ajuste com atualização atômica do saldo.
- Isolamento de dados por conta com Row Level Security (RLS).

## Banco de dados

Projeto Supabase BellaGestao, região South America (São Paulo).

Tabelas:
- profiles
- clients
- services
- appointments
- financial_entries
- inventory_products
- inventory_movements
- business_pages

Todas as tabelas têm RLS habilitado e as políticas restringem os registros privados ao usuário autenticado. Migrações em `supabase/migrations/` incluem o esquema inicial, endereço da página profissional, índices de chaves estrangeiras e a função segura de movimentação de estoque.

## Executar

O frontend é estático e usa módulos ES. Sirva a pasta por um servidor HTTP (não abra o HTML diretamente como arquivo). A biblioteca Supabase JS está fixada via esm.sh no arquivo `app.js`.

A URL do projeto e a chave **publishable** estão configuradas em `app.js`. A chave publishable é própria para uso no navegador; nunca adicione uma chave `service_role` ou uma chave secreta ao frontend ou ao GitHub.

## Importante: etapa em andamento

O app agora autentica usuários e grava/lê os módulos conectados no banco. Ainda faltam:
- Teste completo de cadastro/login no domínio publicado e ajuste das URLs de confirmação de e-mail.
- Página pública com link compartilhável e agendamento externo seguro.
- Upload de fotos/logotipo, personalização visual completa e disponibilidade sem conflitos.
- Página pública com link compartilhável e agendamento externo seguro.
- Upload de fotos/logotipo, personalização visual completa e disponibilidade sem conflitos.
- Edição/exclusão de registros, filtros e relatórios.
- Testes de ponta a ponta e publicação/validação no Vercel.

Não há dados fictícios de clientes ou faturamento nesta versão conectada. Cada conta começa vazia.
