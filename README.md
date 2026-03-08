# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...

# apartment

Terminal 1 — watch pods:

```
  kubectl get pods -n apartment-app -w
```

Terminal 2 — create tenant:

```
POD=$(kubectl get pod -n apartment-app -l app=apartment-app -o jsonpath='{.items[0].metadata.name}')

kubectl exec -n apartment-app $POD -- bundle exec rails runner "
u = User.find_by(email_address: 'charlie@example.com') || User.create!(email_address: 'charlie@example.com', password: 'password123', password_confirmation: 'password123')
u.update!(api_token: SecureRandom.hex(32))
Tenant.find_by(schema_name: 'charlie')&.destroy
Tenant.create!(name: 'Charlie Corp', subdomain: 'charlie', schema_name: 'charlie', owner: u)
puts u.reload.api_token
"
```

Watch Terminal 1 for:

```
postgres-charlie-0   0/1   Pending   0   1s
postgres-charlie-0   0/1   Running   0   5s
postgres-charlie-0   1/1   Running   0   10s
```
