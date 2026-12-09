"""Presentation only: all business calculations are performed by SQL views."""
import csv
from pathlib import Path


def read_rows(folder, name):
    with (folder / f'{name}.csv').open(encoding='utf-8', newline='') as f:
        return list(csv.DictReader(f))


def fmt(value, decimals=2):
    return f'{float(value):,.{decimals}f}' if value not in ('', None) else 'N/A'


def build_report(folder):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    k = read_rows(folder, 'executive_kpis')[0]
    monthly = [r for r in read_rows(folder, 'monthly_sales') if r['core_month'].lower() in ('true', 't')]
    categories = read_rows(folder, 'category_performance')
    rfm = read_rows(folder, 'rfm_summary')
    cohorts = read_rows(folder, 'cohort_retention')
    reviews = read_rows(folder, 'delivery_reviews')
    states = [r for r in read_rows(folder, 'delivery_by_state') if int(r['late_eligible_orders']) >= 100]
    quality = read_rows(folder, 'data_quality')
    concentration = read_rows(folder, 'seller_concentration')[0]
    payments = read_rows(folder, 'payment_methods')
    lines = ['# E-commerce business findings', '', 'Generated from PostgreSQL query results. Currency: BRL.', '',
             '## Executive KPIs', '', '| Metric | Value |', '| --- | ---: |']
    metrics = [('Delivered orders','delivered_orders',0),('Unique customers','customers',0),('Items','items',0),
               ('Merchandise GMV (BRL)','gmv_brl',2),('Average order value (BRL)','aov_brl',2),
               ('Recorded payments (BRL)','recorded_payments_brl',2),('Repeat customers','repeat_customers',0),
               ('Repeat customer rate (%)','repeat_customer_pct',2),('Average review score','mean_review_score',2),
               ('Reviewed orders','reviewed_orders',0),('Mean delivery days','mean_delivery_days',2),
               ('Late delivery rate (%)','late_delivery_pct',2),('Delivery-eligible orders','delivery_eligible_orders',0)]
    lines += [f'| {label} | {fmt(k[col],d)} |' for label,col,d in metrics]
    lines += ['', '## Business findings', '']
    if monthly:
        peak = max(monthly, key=lambda r: float(r['gmv_brl']))
        lines += [f"- The highest merchandise GMV within the core window occurred in {peak['month'][:7]}: BRL {fmt(peak['gmv_brl'])}. This is descriptive, not a forecast."]
    if categories:
        top = categories[0]
        lines += [f"- Leading category: **{top['category']}**, accounting for {fmt(top['gmv_share_pct'])}% of delivered merchandise GMV."]
    lines += [f"- The top ten sellers account for {fmt(concentration['top_10_gmv_pct'])}% of merchandise GMV; assess concentration before making seller decisions.",
              f"- {fmt(k['repeat_customer_pct'])}% of observed purchasing customers placed multiple eligible orders. This is not a churn rate."]
    if reviews:
        for r in reviews:
            lines += [f"- {r['delivery_group']}: mean review score {fmt(r['mean_review_score'])}, based on {fmt(r['reviewed_orders'],0)} reviewed orders."]
    if states:
        top = states[0]
        lines += [f"- Among states with at least 100 eligible orders, {top['customer_state']} has the highest late-delivery rate ({fmt(top['late_pct'])}%). Investigate routes, volume and carrier availability."]
    if payments:
        lines += [f"- Largest recorded payment method by value: {payments[0]['payment_type']} ({fmt(payments[0]['payment_share_pct'])}% of eligible payment value)."]
    lines += ['', '## Data quality', '', '| Check | Value |', '| --- | ---: |']
    lines += [f"| {r['check_name']} | {fmt(r['value'],0)} |" for r in quality]
    lines += ['', '## Customer retention and operations', '',
              '- Inspect cohort retention rather than interpreting one-time customers as churned. Later cohort cells are omitted when not observable.',
              '- Review RFM segment sizes and purchase history before targeting customer campaigns.',
              '- Investigate late delivery and low ratings together; the relationship does not establish causality.',
              '- GMV excludes freight and is not company revenue, net sales or profit. Costs, margins and marketing spend are unavailable.',
              '- Core monthly trends and cohort analysis use January 2017–August 2018; all-time KPIs include the full observed dataset. RFM uses purchases before 1 September 2018.',
              '', '## Output files', '', 'See CSV reports and charts in this directory. See docs/METRICS.md for definitions.']
    (folder / 'business_summary.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    plt.rcParams.update({'figure.dpi': 140, 'axes.spines.top': False, 'axes.spines.right': False, 'font.size': 10})
    def save(fig, filename):
        fig.tight_layout(); fig.savefig(folder / filename, bbox_inches='tight'); plt.close(fig)
    if monthly:
        fig, ax = plt.subplots(figsize=(10,4)); ax.plot([r['month'][:7] for r in monthly],[float(r['gmv_brl'])/1e6 for r in monthly],marker='o',color='#235789')
        ax.tick_params(axis='x',rotation=60); ax.set(title='Monthly merchandise GMV | core window',ylabel='BRL millions'); save(fig,'monthly_gmv.png')
    if categories:
        rows=categories[:10][::-1]; fig,ax=plt.subplots(figsize=(9,5)); ax.barh([r['category'] for r in rows],[float(r['gmv_brl'])/1e6 for r in rows],color='#16877D'); ax.set(title='Top 10 categories by merchandise GMV',xlabel='BRL millions'); save(fig,'top_categories.png')
    if rfm:
        rows=rfm[::-1]; fig,ax=plt.subplots(figsize=(8,4)); ax.barh([r['segment'] for r in rows],[int(r['customers']) for r in rows],color='#235789'); ax.set(title='RFM segments | as of 1 Sep 2018',xlabel='Customers'); save(fig,'rfm_segments.png')
    if cohorts:
        import numpy as np
        months=sorted({r['cohort_month'][:7] for r in cohorts}); ages=sorted({int(r['month_number']) for r in cohorts}); matrix=np.full((len(months),len(ages)),np.nan)
        for r in cohorts: matrix[months.index(r['cohort_month'][:7]),ages.index(int(r['month_number']))]=float(r['retention_pct'])
        # Separate month zero (100% by definition) so small repeat rates remain visible.
        if len(ages)>1:
            fig,ax=plt.subplots(figsize=(12,7)); sub=matrix[:,1:]; vmax=max(1,float(np.nanmax(sub))); im=ax.imshow(sub,aspect='auto',cmap='Blues',vmin=0,vmax=vmax)
            ax.set_xticks(range(len(ages)-1),ages[1:]); ax.set_yticks(range(len(months)),months); ax.set(title='Monthly repeat-purchase cohort activity (month 0 excluded)',xlabel='Months since first observed purchase',ylabel='Cohort'); fig.colorbar(im,ax=ax,label='Active customers (%)'); save(fig,'cohort_retention.png')
    reviewed=[r for r in reviews if r['mean_review_score']]
    if reviewed:
        fig,ax=plt.subplots(figsize=(6,4)); ax.bar([r['delivery_group'] for r in reviewed],[float(r['mean_review_score']) for r in reviewed],color='#16877D'); ax.set(title='Delivery status and mean review score',ylabel='Review score',ylim=(0,5)); save(fig,'delivery_reviews.png')
