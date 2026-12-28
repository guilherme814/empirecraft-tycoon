class_name Taxation
extends RefCounted
## Fiscal simplificado para gameplay. Taxas são parâmetros aproximados do jogo,
## não representam apuração tributária ou aconselhamento fiscal real.

const DEFAULT_PROFILE := {
	"corporate": 0.25,
	"employer_payroll": 0.12,
	"vat": 0.10,
	"dividend_withholding": 0.15,
	"input_credit_ratio": 0.80
}

static func profile(country_id: String) -> Dictionary:
	var id := country_id if country_id != "" else "br"
	var data: Dictionary = GameData._load("tax_profiles")
	var raw: Dictionary = data.get(id, DEFAULT_PROFILE)
	var result := DEFAULT_PROFILE.duplicate()
	for key in result:
		result[key] = clampf(float(raw.get(key, result[key])), 0.0, 0.60)
	result["input_credit_ratio"] = clampf(float(raw.get("input_credit_ratio", result.input_credit_ratio)), 0.0, 1.0)
	return result

## Preço ao consumidor é bruto (inclui IVA/VAT ou imposto sobre consumo).
## O imposto é segregado da receita para não inflar lucro operacional.
static func split_gross_sale(gross_amount: float, country_id: String) -> Dictionary:
	var gross := maxf(0.0, gross_amount)
	var rate := float(profile(country_id).vat)
	var tax := gross * rate / (1.0 + rate)
	return {"gross": gross, "net_revenue": gross - tax, "consumption_tax": tax, "rate": rate}

static func employer_payroll_tax(wages: float, country_id: String) -> float:
	return maxf(0.0, wages) * float(profile(country_id).employer_payroll)

## Crédito recuperável aproximado de imposto pago em componentes e serviços tributáveis.
## O valor-base é custo bruto (com imposto); só a fração elegível gera crédito.
static func input_tax_credit(gross_eligible_cost: float, country_id: String) -> float:
	var p := profile(country_id)
	var rate := float(p.vat)
	var eligible := clampf(float(p.get("input_credit_ratio", 0.80)), 0.0, 1.0)
	return maxf(0.0, gross_eligible_cost) * rate / (1.0 + rate) * eligible


## Lucro negativo vira prejuízo fiscal a compensar em meses futuros.
## O imposto corporativo só incide sobre lucro positivo após compensar perdas.
static func corporate_assessment(taxable_profit: float, loss_carryforward: float, country_id: String) -> Dictionary:
	var carry := maxf(0.0, loss_carryforward)
	if taxable_profit <= 0.0:
		return {
			"profit_before_loss": taxable_profit,
			"loss_used": 0.0,
			"taxable_profit": 0.0,
			"tax": 0.0,
			"loss_carryforward": carry + absf(taxable_profit),
			"rate": float(profile(country_id).corporate)
		}
	var used := minf(carry, taxable_profit)
	var taxable := maxf(0.0, taxable_profit - used)
	var rate := float(profile(country_id).corporate)
	return {
		"profit_before_loss": taxable_profit,
		"loss_used": used,
		"taxable_profit": taxable,
		"tax": taxable * rate,
		"loss_carryforward": carry - used,
		"rate": rate
	}

## Liquida a apuração mensal da empresa. VAT é repassado (fluxo de caixa, não despesa);
## contribuição patronal é despesa operacional dedutível; imposto corporativo é pós-resultado.
static func settle_company(company: Company, gross_payroll: float) -> Dictionary:
	var fiscal := profile(company.origin)
	var vat_collected := maxf(0.0, float(company.vat_due_month))
	var input_credit := maxf(0.0, float(company.vat_input_credit_month))
	var available_credit := input_credit + maxf(0.0, float(company.vat_credit_carryforward))
	var credit_used := minf(vat_collected, available_credit)
	var vat_payable := maxf(0.0, vat_collected - credit_used)
	var credit_carryforward := maxf(0.0, available_credit - credit_used)
	var payroll_tax := employer_payroll_tax(gross_payroll, company.origin)
	if payroll_tax > 0.0:
		company._expense(payroll_tax, "payroll_tax")
	var profit_before_corporate := company.income_month - company.expense_month
	var assessment := corporate_assessment(
		profit_before_corporate,
		float(company.tax_loss_carryforward),
		company.origin
	)
	var corporate_tax := float(assessment.tax)
	if corporate_tax > 0.0:
		company._expense(corporate_tax, "taxes")
	if vat_payable > 0.0:
		company._cash_out(vat_payable, "vat_remittance")
	company.vat_due_month = 0.0
	company.vat_input_credit_month = 0.0
	company.vat_credit_carryforward = credit_carryforward
	company.tax_loss_carryforward = float(assessment.loss_carryforward)
	var total_remitted := vat_payable + payroll_tax + corporate_tax
	company.market.record_tax_revenue(company.origin, "consumption", vat_payable)
	company.market.record_tax_revenue(company.origin, "employer_payroll", payroll_tax)
	company.market.record_tax_revenue(company.origin, "corporate", corporate_tax)
	company.tax_report_last = {
		"country": company.origin if company.origin != "" else "br",
		"gross_sales_tax_collected": vat_collected,
		"input_tax_credit_available": available_credit,
		"input_tax_credit_used": credit_used,
		"input_tax_credit_carryforward": credit_carryforward,
		"consumption_tax_remitted": vat_payable,
		"employer_payroll_tax": payroll_tax,
		"corporate_tax": corporate_tax,
		"total_remitted": total_remitted,
		"profit_before_corporate_tax": profit_before_corporate,
		"taxable_profit_after_losses": float(assessment.taxable_profit),
		"loss_carryforward": company.tax_loss_carryforward,
		"corporate_rate": float(fiscal.corporate),
		"payroll_rate": float(fiscal.employer_payroll),
		"consumption_rate": float(fiscal.vat)
	}
	return company.tax_report_last.duplicate(true)
