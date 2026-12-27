class_name FinanceInsights
extends RefCounted
## Indicadores financeiros derivados. Não altera o caixa nem o ledger da empresa.

static func cash_runway(cash: float, monthly_burn: float) -> float:
	if monthly_burn <= 0.0:
		return INF
	return maxf(0.0, cash) / monthly_burn

static func break_even_revenue(fixed_costs: float, contribution_margin: float) -> float:
	if contribution_margin <= 0.0:
		return INF
	return maxf(0.0, fixed_costs) / contribution_margin

static func project_cash(cash: float, monthly_net_flow: float, months: int) -> Array:
	var result: Array = []
	var balance := cash
	for month in range(0, maxi(0, months) + 1):
		result.append({"month": month, "cash": balance})
		balance += monthly_net_flow
	return result

static func health(cash: float, monthly_revenue: float, monthly_costs: float, debt: float) -> Dictionary:
	var net := monthly_revenue - monthly_costs
	var margin := net / monthly_revenue if monthly_revenue > 0.0 else 0.0
	var burn := maxf(0.0, -net)
	var runway := cash_runway(cash, burn)
	var debt_ratio := debt / maxf(cash + debt, 1.0)
	var status := "healthy"
	if cash < 0.0 or runway < 1.0:
		status = "critical"
	elif runway < 3.0 or debt_ratio > 0.7:
		status = "warning"
	return {
		"revenue": monthly_revenue, "costs": monthly_costs, "net": net,
		"margin": margin, "burn": burn, "runway_months": runway,
		"debt_ratio": debt_ratio, "status": status
	}


## Payload de leitura para o painel fiscal. Mantém valores apurados e pendências atuais separados.
static func tax_summary(company: Company) -> Dictionary:
	var report: Dictionary = company.tax_report_last
	var revenue := maxf(0.0, float(company.last_income) + float(company.last_expense))
	var corporate_tax := maxf(0.0, float(report.get("corporate_tax", 0.0)))
	var payroll_tax := maxf(0.0, float(report.get("employer_payroll_tax", 0.0)))
	var taxable_profit := maxf(0.0, float(report.get("taxable_profit_after_losses", 0.0)))
	var corporate_rate := float(report.get("corporate_rate", Taxation.profile(company.origin).corporate))
	return {
		"country": str(report.get("country", company.origin if company.origin != "" else "br")),
		"consumption_tax_collected": maxf(0.0, float(report.get("gross_sales_tax_collected", 0.0))),
		"consumption_tax_remitted": maxf(0.0, float(report.get("consumption_tax_remitted", 0.0))),
		"input_credit_used": maxf(0.0, float(report.get("input_tax_credit_used", 0.0))),
		"input_credit_carryforward": maxf(0.0, float(company.vat_credit_carryforward)),
		"pending_consumption_tax": maxf(0.0, float(company.vat_due_month)),
		"employer_payroll_tax": payroll_tax,
		"corporate_tax": corporate_tax,
		"total_remitted": maxf(0.0, float(report.get("total_remitted", 0.0))),
		"effective_corporate_rate": corporate_tax / taxable_profit if taxable_profit > 0.0 else 0.0,
		"taxes_over_revenue": (corporate_tax + payroll_tax) / revenue if revenue > 0.0 else 0.0,
		"statutory_corporate_rate": corporate_rate,
		"tax_loss_carryforward": maxf(0.0, float(company.tax_loss_carryforward)),
		"approximation": true
	}

static func validate_ledger(ledger: Dictionary) -> Dictionary:
	var total := 0.0
	var valid := true
	for key in ledger:
		var value := float(ledger[key])
		if not is_finite(value):
			valid = false
		total += value
	return {"valid": valid, "net_result": total, "categories": ledger.size()}
