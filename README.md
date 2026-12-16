# BellaGestão

Aplicativo de gestão para profissionais da beleza, com identidade visual feminina, delicada e moderna.

## Módulos planejados
- Agenda e agendamentos
- Clientes e histórico
- Serviços e preços
- Financeiro: entradas, despesas e recebíveis
- Estoque e movimentações
- Página profissional pública e personalizável

## Banco de dados
O projeto Supabase BellaGestao foi criado na região South America (São Paulo).

A primeira estrutura já está aplicada e verificada:
- profiles
- clients
- services
- appointments
- financial_entries
- inventory_products
- inventory_movements
- business_pages

Todas as tabelas têm Row Level Security habilitado. Os registros privados são isolados por `auth.uid()`. A página pública e a criação segura de agendamentos por visitantes serão implementadas por uma camada própria antes da publicação.

A migração aplicada está versionada em `supabase/migrations/20261216133000_bellagestao_core_schema.sql`.

## Configuração local
1. Copie `.env.example` para `.env.local`.
2. Preencha a URL do projeto e a chave publishable do Supabase.
3. Nunca coloque a chave `service_role` ou qualquer chave secreta no frontend.

## Estado atual
A interface inicial está em `index.html` e ainda é um protótipo visual. O banco e a segurança multiusuário já foram preparados; a próxima etapa é conectar autenticação e os módulos da interface ao banco, substituir os dados fictícios e implementar a página de agendamento público.

Não usar dados fictícios como dados reais de clientes ou faturamento.
